.PHONY: all
all: validate README.md

.PHONY: validate
validate:
	test -f .terraform.lock.hcl || tofu init && tofu validate

README.md: *.tf
	terraform-docs markdown . > README.md
