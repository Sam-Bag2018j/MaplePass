# ============================================================================
#  Discover Canada — Study Guide & Cheat Sheet : export Makefile
# ----------------------------------------------------------------------------
#  make epub   -> EPUB  : clickable hidden answers (best for studying on a device)
#  make pdf    -> PDF   : clean print version; answers REVEALED as an answer key
#  make html   -> HTML  : standalone, clickable answers (open in browser, or
#                          File > Print > Save as PDF for a styled PDF that keeps
#                          the collapsible answers)
#  make all    -> build EPUB + PDF + HTML
#  make clean  -> remove generated files
#  make help   -> show this help (default)
#
#  All targets use pandoc's own --toc (a proper native table of contents with
#  page numbers / navigation), so the hand-written TOC at the top of the
#  markdown is removed during conversion (it exists for reading the .md on
#  GitHub). The PDF target also reveals the collapsible answers and strips
#  decorative emoji, because LaTeX renders neither.
#
#  Requirements: pandoc, perl, sed (built in). PDF also needs a LaTeX engine:
#    brew install pandoc ; brew install --cask mactex-no-gui
# ============================================================================

MD     := Discover-Canada-Study-Guide-and-Cheat-Sheet.md
BASE   := Discover-Canada-Study-Guide-and-Cheat-Sheet
TITLE  := Discover Canada — Study Guide & Cheat Sheet
AUTHOR := Citizenship Test Prep
PANDOC := pandoc

# Drop the hand-written Table of Contents block (pandoc --toc replaces it)
STRIPTOC := sed '/Table of Contents/,/^---$$/d'

.DEFAULT_GOAL := help
.PHONY: all epub pdf html clean help

all: epub pdf html

epub: $(MD)
	$(STRIPTOC) "$(MD)" | $(PANDOC) -f markdown -o "$(BASE).epub" \
		--metadata title="$(TITLE)" --metadata author="$(AUTHOR)" \
		--toc --toc-depth=2
	@echo "✅ Built $(BASE).epub  (answers stay clickable)"

html: $(MD)
	$(STRIPTOC) "$(MD)" | $(PANDOC) -f markdown -o "$(BASE).html" \
		--metadata title="$(TITLE)" --metadata author="$(AUTHOR)" \
		--standalone --toc --toc-depth=2 --embed-resources
	@echo "✅ Built $(BASE).html  (open in a browser; File > Print > Save as PDF)"

# PDF preprocessing (perl, line by line):
#  - convert a few symbols LaTeX fonts lack ([ ], ->, >=, <=)
#  - strip decorative emoji (Latin accents/punctuation are kept)
#  - collapse stray double spaces left in headings
#  - reveal each <details> answer as a bold "Answer:" line, drop </details>
pdf: $(MD)
	$(STRIPTOC) "$(MD)" | perl -CSD -pe '\
	  s/\x{2610}/[ ]/g; s/\x{2192}/->/g; s/\x{2265}/>=/g; s/\x{2264}/<=/g; \
	  s/[\x{1F000}-\x{1FAFF}\x{2300}-\x{23FF}\x{2460}-\x{24FF}\x{2600}-\x{27BF}\x{2B00}-\x{2BFF}\x{2190}-\x{21FF}\x{FE0F}\x{200D}]//g; \
	  if (/^\x{23}/){ s/[ \t]{2,}/ /g; s/[ \t]+$$//; } \
	  s{<details><summary>\s*(.*?)\s*</summary>}{\n\n**$$1:**}g; \
	  s{</details>}{}g;' \
	| $(PANDOC) -f markdown -o "$(BASE).pdf" \
		--metadata title="$(TITLE)" --metadata author="$(AUTHOR)" \
		--toc --toc-depth=2 \
		--pdf-engine=xelatex \
		-V geometry:margin=0.9in -V fontsize=11pt \
		-V colorlinks=true -V linkcolor=RoyalBlue -V toccolor=black \
		-V linestretch=1.05
	@echo "✅ Built $(BASE).pdf  (answers shown as an answer key)"

clean:
	@rm -f "$(BASE).epub" "$(BASE).pdf" "$(BASE).html"
	@echo "🧹 Cleaned generated files"

help:
	@echo ""
	@echo "Discover Canada — export targets:"
	@echo "  make epub    EPUB  (clickable hidden answers — best for studying)"
	@echo "  make pdf     PDF   (clean print; answers revealed as an answer key)"
	@echo "  make html    HTML  (clickable answers; print to PDF from a browser)"
	@echo "  make all     build EPUB + PDF + HTML"
	@echo "  make clean   remove generated files"
	@echo ""
