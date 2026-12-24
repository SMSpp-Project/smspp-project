-- include-wiki.lua
-- A line `<!-- include: docs/wiki/<Page>.md -->` of a chapter becomes the
-- page of the Wiki written in that file of the umbrella, so that the text is
-- written once, as hooks.py does on the web site. The page is made a part of
-- the appendix whose letter is in the id {#app-X} of its chapter: each
-- heading gets the id X-<anchor>, with the anchor that GitLab gives it, and
-- those of level 2 the number X.1, X.2, ...; a link to a section of the page
-- goes to that id, a link to another page of the Wiki goes to the Wiki, and
-- the line [[_TOC_]] of GitLab is dropped, as is the \ of a \| in code.
-- Run before crossref-link.lua, which then takes the links to the sections
-- as those of any chapter.

local WIKI = 'https://gitlab.com/smspp/smspp-project/-/wikis/'
local here = PANDOC_SCRIPT_FILE:match('(.*/)') or './'
local ROOT = os.getenv('SMSPP_ROOT') or (here .. '../../')
local READER = 'markdown+tex_math_dollars+pipe_tables+fenced_code_attributes'

-- the anchor of a heading on GitLab: lower case, the characters that are
-- neither of a word nor - nor a space dropped, a space made -, and a run of
-- - made one
local function slug(text)
  local s = text:lower():gsub('[^%w%-_ ]', ''):gsub(' ', '-'):gsub('%-+', '-')
  return s
end

local function include(path, letter, chapter)
  local f = io.open(ROOT .. path, 'r')
  if not f then
    error('include-wiki.lua: cannot read ' .. ROOT .. path)
  end
  local text = f:read('a'):gsub('\n%[%[_TOC_%]%]\n', '\n')
  f:close()
  local doc = pandoc.read(text, READER)
  local n, seen = 0, {}
  doc = doc:walk({
    Header = function(h)
      local a = slug(pandoc.utils.stringify(h.content))
      local id, k = a, 1
      while seen[id] do
        id = a .. '-' .. k
        k = k + 1
      end
      seen[id] = true
      h.identifier = letter .. '-' .. id
      if h.level == 2 then
        n = n + 1
        h.content:insert(1, pandoc.Space())
        h.content:insert(1, pandoc.Str(letter .. '.' .. n))
      end
      return h
    end,
    -- a | within the code of a cell of a table is written \| on GitLab
    Code = function(c)
      c.text = c.text:gsub('\\|', '|')
      return c
    end,
    Link = function(l)
      local t = l.target
      if t:match('^#') then
        l.target = chapter .. '#' .. letter .. '-' .. t:sub(2)
      elseif not t:match('^%a+:') and not t:match('^/') then
        l.target = WIKI .. t
      end
      return l
    end,
  })
  return doc.blocks
end

function Pandoc(doc)
  local letter, out = nil, pandoc.List()
  for _, b in ipairs(doc.blocks) do
    if b.t == 'Header' and b.level == 1 then
      letter = b.identifier:match('^app%-(%u)$')
    end
    local path = b.t == 'RawBlock' and b.format == 'html'
                 and b.text:match('^<!%-%-%s*include:%s*(%S+)%s*%-%->$')
    if path then
      if not letter then
        error('include-wiki.lua: ' .. path .. ' outside an appendix')
      end
      -- the file of a link is not read in the PDF [see crossref-link.lua]
      out:extend(include(path, letter, 'app-' .. letter .. '.md'))
    else
      out:insert(b)
    end
  end
  doc.blocks = out
  return doc
end
