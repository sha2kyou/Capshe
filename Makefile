check:
	bash scripts/compile-check.sh

verify:
	bash scripts/rebuild-and-open.sh

release-check:
	bash scripts/bundle.sh --release
