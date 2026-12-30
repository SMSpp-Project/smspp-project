# Contributing

When contributing to this project, please first discuss the change you wish to
make via issue, email, or any other method with the authors before
making a change.

Please note we have a code of conduct, please follow it in all your interactions
with the project.

If your contribution is an entirely new module (a new `:Block` and/or
`:Solver` repository), start it from the
[ModuleTemplate](https://gitlab.com/smspp-develop/moduletemplate) repository (in the
private `smspp-develop` group of the SMS++ developers): its
`init.sh` script generates a complete module in the standard SMS++ layout
(builds, CI, tests and boilerplate) and registers it in the umbrella project.

## Merge Request Process

1. Remove any build and temporary files before committing the changes.

2. Update the Changelog accordingly.
   The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

   Say in the commit itself what it changes, with the trailer

       Changelog: Added
       Changelog-entry: `MCFSolver::get_var_direction()`, which writes the
         cycle of negative cost that certifies the unboundedness of the flow

   where the first line is one of the sections of the format (`Added`,
   `Changed`, `Deprecated`, `Removed`, `Fixed`, `Security`) and the second
   is the entry as it will read in the `CHANGELOG.md`, carried on as many
   lines as it takes. The entry is written when the work is done and is
   understood, rather than reconstructed at the release out of a year of
   commits, and `changelog draft` collects the trailers of a release into
   the draft of its changelog.

   A commit that changes nothing worth telling — a rename of a local
   variable, a comment, the formatting of a file — says so with
   `[skip changelog]` anywhere in its message.

   The pipeline holds this: `changelog check` reads the `CHANGELOG.md` of
   the project and complains about what does not keep the format, and on a
   merge request `changelog coverage` asks for a trailer, or the marker, or
   an entry of `[Unreleased]` covering each of its commits. The tool is
   `changelog` in the umbrella, and works on one repository at a time with
   `--repo`.

   Besides the format, `check` asks that a released version say what it was
   released with and say it once: an entry that is also in another release,
   a section named twice in the same release, an entry sitting under no
   section at all and a formula between dollars, which Markdown does not
   build, are each a complaint. The form of the file — the blanks at the
   end of a line, the blank line between two entries, the case an entry of
   `[Unreleased]` opens with and the full stop it closes with — is not a
   complaint but a command: `changelog tidy -w` puts it as the project
   writes it.

   The documentation goes with the change in the same merge request: the
   `README.md` and the Doxygen of the module, and the User Manual in
   `manual/` of the umbrella, i.e., the row of a new `:Block` or `:Solver`
   in appendix D with its factory names, and every sentence of the
   chapters and recipes that names what the change adds, renames or
   alters (`grep -rn` on `manual/chapters` finds them), with the note
   "since SMS++ x.y.z" when it comes after the last release.

   The pages of the wiki, which do not change with the version, are
   written in `docs/wiki` of the umbrella, by a merge request like the
   code, and the job `wiki` of the pipeline of `develop` publishes them; a
   page edited from the browser of the wiki stops the publication until
   the change is copied into `docs/wiki`, by a commit whose message ends
   with `Wiki-copied: <commit of the wiki>` [see `wiki-publish`]. The
   installation guide (`manual/install`) and the other guides
   (`manual/guides`) change with the version, and are published with the
   manual. A command block of the installation guide marked
   by a line `<!-- check: <name> -->` is run by the CI as it is written,
   and `ci/guide-check check` says whether the guide still agrees with
   the scripts, the files of the umbrella and the other pages.

3. Write the code and the configurations in the style of SMS++, which the
   pipeline of a merge request checks, failing until they are in it.
   From the umbrella,

       scripts/smspp-format --since origin/develop <files>

   puts them there: in a C++ source it formats only the lines changed
   since `origin/develop`, so that the code around them stays as it was
   written (the layout of the existing code is in part made by hand, e.g.,
   where a long line breaks and how its continuation aligns, and no
   formatter reproduces it), and a `.txt` configuration whole.

   The formatters are those of the repository
   [code-style](https://github.com/dmeoli/code-style), which the umbrella
   holds as the submodule `scripts/code-style` (at a tag, so that the
   style changes only when the umbrella moves it), and `smspp-format` runs
   its `code-format`: the C++ sources go to its `format.py`, the `.txt`
   configurations to `scripts/cfgformat.py`, as the `.code-format` at the
   root of the umbrella says. The C++ style is the one of its
   `.clang-format` (an indentation of one space, `if( x )`, `v[ i ]`,
   `std::vector< int >`, `T * p`, 79 columns at most), with what
   `format.py` adds to it: `return( x );` and `throw( e );`, a
   space before every comma (`f( a , b )`), the closing brace of a block
   on the indentation of the block, the opening brace of a function
   defined out of a class on a line of its own. The configurations have
   the layout of `scripts/cfgformat.py`: the box of the head and of the
   end, 77 columns wide, with the name of the file; the values and their
   comments in columns; the structural comments of a `ComputeConfig`
   (`# number of integer parameters`, `# now all the integer parameters`,
   `# [none]`) written as everywhere; a configuration that it cannot read
   with the grammar of the core is reported and not changed. The two
   check that what they change is only the layout: the tokens of a
   configuration that SMS++ reads stay the same.

   An IDE can run the formatter on the file it shows, e.g., CLion as an
   external tool (`scripts/code-style/ide-format`, which finds
   `smspp-format`) bound to Ctrl+Alt+L, and
   `scripts/code-style/hooks/install-hooks .` installs in the umbrella and
   in every submodule a pre-commit hook of git that stops a commit whose
   files are not in the style. When the check of a merge request fails, its
   job keeps the changes that put the files in the style as the artifact
   `style.patch` (`git apply style.patch`), and posts them on the merge
   request as suggestions that are applied with one click, when the
   variable `STYLE_TOKEN` of the group holds an access token. A merge
   request that has to keep a layout of its own says so with
   `[skip style]` in its title.

4. Put each piece where it belongs, as the rest of SMS++ does. What is
   general goes in the general layer (the core, or the base class of a
   family), so that every class that derives from it gets it; conversely,
   the core takes only mechanisms that are evidently independent of the
   `:Solver` at hand, and what only one `:Solver` needs stays in it. A
   module depends on another one only where it needs its classes, never to
   call one of its methods for convenience, and the comments of a class do
   not name classes it does not depend on (the core names no module, a
   `:Block` names no `:Solver`). Whoever owns an object manages its memory:
   e.g., an empty `std::vector` may mean "all 0", the setter allocates it
   when needed, and the getter may return it empty. A class that redefines
   some of the `set_par()` or of the `get_*_par()` of its base writes `using
   Base::set_par;` (and the same for each `get_*_par()`) in its public part,
   for the reason given in section B.3 of the manual.

5. The pipelines run on GitLab; on GitHub, the workflow `CI` of each mirror
   runs the same pipeline, i.e., the jobs of its `.gitlab-ci.yml`, each in
   its image, with its rules, variables, caches and artifacts
   (`ci/gitlab-on-github`, by the workflow `gitlab-ci.yml` of the umbrella
   that every `ci.yml` calls). It runs on every push to develop and master,
   and on any other push when GitLab cannot run it, i.e., when the variable
   `CI_ON_GITHUB` is 1 in the project, or when the pipeline of GitLab of the
   same commit failed because the minutes of CI of the group are spent; in
   the latter case it also sets `CI_ON_GITHUB` to 1 in every project, as the
   workflow `ci-quota-switch.yml` of the umbrella does every quarter of an
   hour. With `CI_ON_GITHUB` at 1, GitLab creates no pipeline, and each job
   of GitHub posts its state on the commit of GitLab under its name of
   GitLab, so that the commit and the merge request show the outcome with a
   link to the run (a commit on which no job runs, e.g., one that only
   touches the CHANGELOG, gets the state `pipeline`, success); a branch with an open merge request runs the pipeline
   of the merge request, and the schedules of the umbrella (the nightly
   build and test, the CHANGELOG of every module) run on GitHub too. The
   switch also starts the workflow on the last commit of a branch whose push
   started no run on the mirror (develop and master always, every branch while
   it is on). The switch gives the minutes back to GitLab when they return: it
   tries a job of one second every three hours (allowed to fail, so that the
   probe that finds the minutes still spent is no failed pipeline notified
   by mail), and deletes the variables it set in the next month anyway; one
   set by hand is left alone, and a single pipeline is run on GitLab anyway
   with `CI_ON_GITHUB` set to 0 among its variables. The jobs that act on
   GitLab itself (releases, tags) and those of a runner of their own do not
   run on GitHub, and Pages builds the manual there only as a check, without
   publishing it. The jobs of GitHub read the access token of GitLab in the
   secret `GITLAB_STATUS_TOKEN` of the organization `SMSpp-Project`, which
   every mirror inherits, a new one included, so that a mirror needs no
   secret of its own; the exception is the private mirror of a private
   project (BDMinQuadSolver), which on the free plan of GitHub inherits no
   secret of the organization and has that secret of its own, and whose jobs
   read the project from the mirror, with the token of the job of GitHub.

6. The version is derived automatically from the most recent git tag (see
   `cmake/DeriveVersion.cmake`), so there is no version number to bump by hand:
   cutting a release is just tagging the release commit, e.g. `git tag x.y.z`,
   whose pipeline publishes its documentation at `/x.y.z/` of GitLab Pages,
   and adding its row to `docs/wiki/Releases.md`.
   This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

7. You may merge the Merge Request in once you have the sign-off of one 
   of the project maintainers, or if you do not have permission to do that,
   you may request the maintainer to merge it for you.

## Code of Conduct

### Our Pledge

In the interest of fostering an open and welcoming environment, we as
contributors and maintainers pledge to making participation in our project and
our community a harassment-free experience for everyone, regardless of age,
body size, disability, ethnicity, gender identity and expression, level of
experience, nationality, personal appearance, race, religion, or sexual identity
and orientation.

### Our Standards

Examples of behavior that contributes to creating a positive environment
include:

* Using welcoming and inclusive language
* Being respectful of differing viewpoints and experiences
* Gracefully accepting constructive criticism
* Focusing on what is best for the community
* Showing empathy towards other community members

Examples of unacceptable behavior by participants include:

* The use of sexualized language or imagery and unwelcome sexual attention or
  advances
* Trolling, insulting/derogatory comments, and personal or political attacks
* Public or private harassment
* Publishing others' private information, such as a physical or electronic
  address, without explicit permission
* Other conduct which could reasonably be considered inappropriate in a
  professional setting

### Our Responsibilities

Project maintainers are responsible for clarifying the standards of acceptable
behavior and are expected to take appropriate and fair corrective action in
response to any instances of unacceptable behavior.

Project maintainers have the right and responsibility to remove, edit, or
reject comments, commits, code, wiki edits, issues, and other contributions
that are not aligned to this Code of Conduct, or to ban temporarily or
permanently any contributor for other behaviors that they deem inappropriate,
threatening, offensive, or harmful.

### Scope

This Code of Conduct applies both within project spaces and in public spaces
when an individual is representing the project or its community. Examples of
representing a project or community include using an official project e-mail
address, posting via an official social media account, or acting as an appointed
representative at an online or offline event. Representation of a project may be
further defined and clarified by project maintainers.

### Enforcement

Instances of abusive, harassing, or otherwise unacceptable behavior may be
reported by contacting the project team.
All complaints will be reviewed and investigated and will result in a response
that is deemed necessary and appropriate to the circumstances. The project team
is obligated to maintain confidentiality with regard to the reporter of an
incident. Further details of specific enforcement policies may be posted
separately.

Project maintainers who do not follow or enforce the Code of Conduct in good
faith may face temporary or permanent repercussions as determined by other
members of the project's leadership.

### Attribution

This Code of Conduct is adapted from the [Contributor Covenant][homepage],
version 1.4, available at [http://contributor-covenant.org/version/1/4][version]

[homepage]: http://contributor-covenant.org
[version]: http://contributor-covenant.org/version/1/4/
