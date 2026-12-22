# Makefile for the SMS++ User Manual (single source -> web + PDF).
# Run from manual/build/.
#
#   make pdf     # arXiv-ready PDF via Pandoc + pdflatex  -> ../SMS++-manual.pdf
#   make html    # static MkDocs site                     -> ../../manual-site/
#   make serve   # live MkDocs preview at 127.0.0.1:8000
#   make figures # (re)generate any missing .svg from .pdf in ../figures,
#                # and the dark variant -dark.svg of each .svg
#   make clean   # remove build artefacts
#
# Prerequisites:
#   pandoc, a LaTeX distribution (pdflatex + the usual packages),
#   python3 with mkdocs + mkdocs-material + mkdocs-glightbox +
#   pymdown-extensions,
#   poppler-utils (pdftocairo) for figure conversion.

MANUAL  := ..
FIGDIR  := $(MANUAL)/figures
PDF_OUT := $(MANUAL)/SMS++-manual.pdf

.PHONY: pdf html serve figures clean

pdf: figures
	pandoc --defaults=pandoc.yaml -o $(PDF_OUT)
	@echo "PDF written to $(PDF_OUT)"

html: figures
	mkdocs build -f mkdocs.yml
	@echo "Static site written to ../../manual-site/"

serve:
	mkdocs serve -f mkdocs.yml

# For every figure shipped as a .pdf, ensure a .svg counterpart exists
# for the web build (and vice versa is assumed already present).
figures:
	@for pdf in $(FIGDIR)/*.pdf; do \
	  svg="$${pdf%.pdf}.svg"; \
	  if [ ! -f "$$svg" ]; then \
	    echo "pdftocairo -svg $$pdf -> $$svg"; \
	    pdftocairo -svg "$$pdf" "$$svg"; \
	  fi; \
	done
	@# the variant of each figure for the dark theme of the site
	@for svg in $(FIGDIR)/*.svg; do \
	  case "$$svg" in *-dark.svg) continue ;; esac; \
	  dark="$${svg%.svg}-dark.svg"; \
	  if [ ! -f "$$dark" ] || [ "$$svg" -nt "$$dark" ]; then \
	    echo "svg-dark.py $$svg -> $$dark"; \
	    python3 svg-dark.py "$$svg" "$$dark"; \
	  fi; \
	done

clean:
	rm -rf ../../manual-site
	rm -f $(PDF_OUT)
