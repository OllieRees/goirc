SUBDIRS := server client

# Sub-targets that should forward to $(dir)/Makefile
FORWARD_TARGETS := build test clean

.PHONY: $(FORWARD_TARGETS) $(SUBDIRS)

$(FORWARD_TARGETS):
	@target=$@; \
	dirs="$(filter $(SUBDIRS),$(MAKECMDGOALS))"; \
	if [ -z "$$dirs" ]; then \
		echo "Usage: make $$target <$(subst $(eval ) ,|,$(SUBDIRS))>"; \
		exit 2; \
	fi; \
	for d in $$dirs; do \
		$(MAKE) -C "$$d" "$$target" || exit $$?; \
	done

# Absorb the directory names on the command line so Make doesn't fail on them
$(SUBDIRS):
	@: