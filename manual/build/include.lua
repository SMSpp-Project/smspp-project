-- include.lua
-- A line `<!-- include: <file> -->` of an appendix becomes the page written
-- in that file of the umbrella (e.g., manual/install/Installing-SMS++.md),
-- so that the text is written once and is also read as it is on GitLab, as
-- hooks.py does on the web site. The page is made a part of the appendix
-- whose letter is in the id {#app-X} of its chapter: each heading gets the
-- id X-<anchor>, with the anchor that GitLab gives it (followed by -1, -2,
-- ... if an earlier page of the appendix has it), a page with a title has
-- its headings one level down, and those of level 2 get the numbers X.1,
-- X.2, ... through the pages of the appendix. A link to a page so included,
-- or to one of its sections, goes to its heading in the appendix, while one
-- to another page of the manual that is not a chapter (the guides) goes to
-- that page on the web site, of the version SMSPP_DOCS_VERSION (by default
-- to its file on GitLab); the line [[_TOC_]] of GitLab is dropped, as is the
-- \ of a \| in code. Run before crossref-link.lua, which then takes the
-- links to the sections as those of any chapter.

local here = PANDOC_SCRIPT_FILE:match('(.*/)') or './'
local ROOT = os.getenv('SMSPP_ROOT') or (here .. '../../')
-- the guides on the web site of the version SMSPP_DOCS_VERSION, or, until
-- the site of each version is published, their files on GitLab
local VERSION = os.getenv('SMSPP_DOCS_VERSION')
local SITE = VERSION and ('https://smspp.gitlab.io/smspp-project/' .. VERSION
                          .. '/')
             or 'https://gitlab.com/smspp/smspp-project/-/blob/develop/'
local READER = 'markdown+tex_math_dollars+pipe_tables+fenced_code_attributes'
local CHAPTERS = 'manual/chapters/'

-- the anchor of a heading on GitLab: lower case, the characters that are
-- neither of a word nor - nor a space dropped, a space made -, and a run of
-- - made one
local function slug(text)
  local s = text:lower():gsub('[^%w%-_ ]', ''):gsub(' ', '-'):gsub('%-+', '-')
  return s
end

-- the file and the anchor of the link target written in the file base
local function resolve(base, target)
  if target:match('^%a+:') or target:match('^/') then
    return nil
  end
  local path, anchor = target:match('^([^#]*)#?(.*)$')
  if path == '' then
    return base, anchor
  end
  local parts = {}
  for p in (base:match('(.*/)') or ''):gmatch('[^/]+') do
    parts[#parts + 1] = p
  end
  for p in path:gmatch('[^/]+') do
    if p == '..' then
      parts[#parts] = nil
    elseif p ~= '.' then
      parts[#parts + 1] = p
    end
  end
  return table.concat(parts, '/'), anchor
end

local pages = {}  -- the file of each included page -> its ids and its text

local function read(path, letter, used, n)
  local f = io.open(ROOT .. path, 'r')
  if not f then
    error('include.lua: cannot read ' .. ROOT .. path)
  end
  local text = f:read('a'):gsub('\n%[%[_TOC_%]%]\n', '\n')
  f:close()
  local doc = pandoc.read(text, READER)
  local ids, seen, shift = { [''] = 'app-' .. letter }, {}, 0
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Header' and b.level == 1 then
      shift = 1
    end
  end
  doc = doc:walk({
    Header = function(h)
      local a = slug(pandoc.utils.stringify(h.content))
      local id, k = a, 1
      while seen[id] do
        id, k = a .. '-' .. k, k + 1
      end
      seen[id] = true
      local i, j = letter .. '-' .. id, 1
      while used[i] do
        i, j = letter .. '-' .. id .. '-' .. j, j + 1
      end
      used[i] = true
      ids[id] = i
      h.identifier = i
      h.level = h.level + shift
      if h.level == 2 then
        n = n + 1
        h.content:insert(1, pandoc.Space())
        h.content:insert(1, pandoc.Str(letter .. '.' .. n))
        if shift == 1 then
          ids[''] = i
        end
      end
      return h
    end,
    -- a | within the code of a cell of a table is written \| on GitLab
    Code = function(c)
      c.text = c.text:gsub('\\|', '|')
      return c
    end,
  })
  pages[path] = { ids = ids, blocks = doc.blocks, letter = letter }
  return n
end

-- the link l written in the file base
local function relink(l, base)
  local path, anchor = resolve(base, l.target)
  if not path then
    return l
  end
  local page = pages[path]
  if page then
    -- the file of a link is not read in the PDF [see crossref-link.lua]
    l.target = 'app-' .. page.letter .. '.md#'
               .. (page.ids[anchor] or anchor)
  elseif path:match('%.md$') and path:sub(1, #CHAPTERS) ~= CHAPTERS then
    l.target = SITE .. (VERSION and path:gsub('%.md$', '.html') or path)
               .. (anchor ~= '' and '#' .. anchor or '')
  end
  return l
end

local function include_of(b)
  return b.t == 'RawBlock' and b.format == 'html'
         and b.text:match('^<!%-%-%s*include:%s*(%S+)%s*%-%->$')
end

function Pandoc(doc)
  local letter, used, n = nil, {}, 0
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Header' and b.level == 1 then
      letter, used, n = b.identifier:match('^app%-(%u)$'), {}, 0
    end
    local path = include_of(b)
    if path then
      if not letter then
        error('include.lua: ' .. path .. ' outside an appendix')
      end
      n = read(path, letter, used, n)
    end
  end
  local out = pandoc.List()
  for _, b in ipairs(doc.blocks) do
    local path = include_of(b)
    if path then
      out:extend(pandoc.Blocks(pages[path].blocks):walk({
        Link = function(l) return relink(l, path) end }))
    else
      out:insert(pandoc.walk_block(b, {
        Link = function(l) return relink(l, CHAPTERS .. 'x.md') end }))
    end
  end
  doc.blocks = out
  return doc
end
