# usage: make help

# automake: explicitly set the supported suffixes
SUFFIXES = .w .scm .sh

# define the programs to install
nobase_bin_SCRIPTS = dryads-wake

# where to install guile modules to import
# nobase_ as prefix prevents stripping leading directories
# see https://www.gnu.org/software/automake/manual/html_node/Alternative.html#index-nobase_005f
siteschemedir = $(datarootdir)/guile/site/$(GUILE_EFFECTIVE_VERSION)
nobase_sitescheme_DATA = language/wisp.scm language/wisp/spec.scm
sitewispdir = $(datarootdir)/guile/site/$(GUILE_EFFECTIVE_VERSION)
nobase_sitewisp_DATA = d6.w doctests.w dryads-wake.w game-helpers.w erwachen-mystischer-wesen.w ypp.w enter.w names.w websocket.w analyze-plot.w $(wildcard chapter/*.w)

GOSCMBJECTS = $(nobase_sitescheme_DATA:%.scm=%.go)
nobase_goscm_DATA = $(GOSCMBJECTS)
goscmdir=$(libdir)/guile/$(GUILE_EFFECTIVE_VERSION)/site-ccache

GOWBJECTS = $(nobase_sitewisp_DATA:%.w=%.go)
nobase_gow_DATA = $(GOWBJECTS)
gowdir=$(libdir)/guile/$(GUILE_EFFECTIVE_VERSION)/site-ccache

# Make sure source files are installed first, so that the mtime of
# installed compiled files is greater than that of installed source
# files.  See
# <http://lists.gnu.org/archive/html/guile-devel/2010-07/msg00125.html>
# for details. The missing underscore before DATA is intentional.
guile_install_gow_files = install-nobase_gowDATA
$(guile_install_gow_files): install-nobase_sitewispDATA
guile_install_goscm_files = install-nobase_goscmDATA
$(guile_install_goscm_files): install-nobase_siteschemeDATA

EXTRA_DIST = $(nobase_bin_SCRIPTS) m4 AUTHORS.in simpletest.sh README.Ypp $(nobase_sitewisp_DATA) $(nobase_sitescheme_DATA)
CLEANFILES = $(GOSCMBJECTS) $(GOWBJECTS)
DISTCLEANFILES = 
# don't spout out lots of stuff at each distcheck. Disable for debugging.
AM_DISTCHECK_CONFIGURE_FLAGS="--quiet"

# precompile all scheme files
.w.scm:
	wisp2lisp "$<" > "$@"
.scm.go:
	$(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ $(GUILE_WARNINGS) -o "$@" "$<"
.w.go:
	$(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -c '(import (language wisp spec))' && $(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ -f wisp $(GUILE_WARNINGS) -o "$@" "$<"
## dryads wake needs cached files from dependencies that do not get created by guild, so we import from guile once
dryads-wake.go : dryads-wake.w enter.scm doctests.scm game-helpers.scm analyze-plot.scm analyze-plot.go enter.go doctests.go game-helpers.go  chapter/01-first-encounter.scm chapter/02-summer-market.scm chapter/03-village-gathering.scm chapter/zz-ends.scm Makefile.am
	$(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -c '(import (language wisp spec))' && $(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ --language=wisp -x .w -c 'import : dryads-wake' && $(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ -f wisp $(GUILE_WARNINGS) -o "$@" "$<"
d6.go : d6.w doctests.go Makefile.am
	$(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -c '(import (language wisp spec))' && $(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ --language=wisp -x .w -c 'import : d6' && $(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ -f wisp $(GUILE_WARNINGS) -o "$@" "$<"
erwachen-mystischer-wesen.go : erwachen-mystischer-wesen.w dryads-wake.go enter.go doctests.go game-helpers.go Makefile.am
	$(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -c '(import (language wisp spec))' && $(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ --language=wisp -x .w -c 'import : dryads-wake' && $(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ -f wisp $(GUILE_WARNINGS) -o "$@" "$<"
ypp.go : ypp.w enter.go doctests.go
	$(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -c '(import (language wisp spec))' && $(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ --language=wisp -x .w -c 'import : dryads-wake' && $(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ -f wisp $(GUILE_WARNINGS) -o "$@" "$<"
game-helpers.go : game-helpers.w websocket.scm names.scm d6.scm enter.scm websocket.go names.go d6.go enter.go doctests.go
	$(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -c '(import (language wisp spec))' && $(GUILE) -L @abs_top_builddir@ -L @abs_top_srcdir@ -x .w --language=wisp -c 'import : dryads-wake' && $(GUILE_TOOLS) compile -L @abs_top_builddir@ -L @abs_top_srcdir@ -f wisp $(GUILE_WARNINGS) -o "$@" "$<"
enter.go : enter.w doctests.go
language/wisp/spec.go: language/wisp/spec.scm language/wisp.go 

dryads-wake : dryads-wake.w Makefile.am
	head -n "$$(grep -hnm1 '!#' "$<"  | cut -f1 -d:)" "$<" | sed 's,-L $$(dirname $$(realpath "$$0")) -C $$(dirname $$(realpath "$$0")),-L "$(sitewispdir)" -C "$(gowdir)" -C "$(goscmdir)" -L "$$GUIX_ENVIRONMENT/share/guile/site/3.0/" -C "$$GUIX_ENVIRONMENT/lib/guile/3.0/site-ccache/",' > "$@"

TESTS=simpletest.sh

ACLOCAL_AMFLAGS = -I m4

.PHONY: help
help: ## Show this help message.
	@echo 'Usage:'
	@echo ':make [target] ...' | sed "s/\(target\)/\\x1b[36m\1\\x1b[m/" | column -c2 -t -s :
	@echo
	@echo 'make without target bootstraps and prepares wisp'
	@echo
	@echo 'Custom targets:'
	@echo -e "$$(grep -hE '^\S+:.*##' $(MAKEFILE_LIST) | sed -e 's/:.*##\s*/:/' -e 's/^\(.\+\):\(.*\)/:\\x1b[36m\1\\x1b[m:\2/' | column -c2 -t -s :)"
	@echo
	@echo '(see ./configure --help for setup options)'


# create basic files for the tarballl
.SECONDARY: ChangeLog AUTHORS
ChangeLog: ## create the ChangeLog from the history
	echo "For user-visible changes, see the NEWS file" > "$@"
	echo >> "$@"
	if test -d "@abs_top_srcdir@/.git"; then cd @abs_top_srcdir@; git log --date-order --date=short | sed -e '/^commit.*$/d' | awk '/^Author/ {sub(/\\$/,""); getline t; print $0 t; next}; 1' | sed -e 's/^Author: //g' | sed -e 's/\(.*\)>Date:   \([0-9]*-[0-9]*-[0-9]*\)/\2  \1>/g' | sed -e 's/^\(.*\) \(\)\t\(.*\)/\3    \1    \2/g' >> "$@"; cd -; fi
	if test -d "@abs_top_srcdir@/.hg"; then hg -R "@abs_top_srcdir@" log --style changelog >> "$@"; fi
AUTHORS: AUTHORS.in ## create the AUTHORS file from the history and AUTHORS.in
	cp "$<" "$@"
	if test -d "@abs_top_srcdir@/.git"; then cd "@abs_top_srcdir@"; git log --format='%aN' | sort -u >> "$@"; cd -; fi
	if test -d "@abs_top_srcdir@/.hg"; then hg -R "@abs_top_srcdir@" --config extensions.churn= churn -t "{author}" >> "$@"; fi
