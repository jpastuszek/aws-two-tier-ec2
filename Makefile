.PHONY: all
all: format validate README.md

.PHONY: validate
validate:
	test -f .terraform.lock.hcl || tofu init && tofu validate

.PHONY: format
format:
	tofu fmt

README.md: *.tf
	terraform-docs markdown . > README.md
