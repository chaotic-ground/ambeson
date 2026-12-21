# Changelog

## [0.2.0](https://github.com/chaotic-ground/ambeson/compare/v0.1.0...v0.2.0) (2026-12-21)


### Features

* add json_index and _in readers ([#27](https://github.com/chaotic-ground/ambeson/issues/27)) ([ad2b99b](https://github.com/chaotic-ground/ambeson/commit/ad2b99b1f679befe02f06a95fecca32ddf839563))
* depend on amber-json-escape and amber-json-path through Jura ([#30](https://github.com/chaotic-ground/ambeson/issues/30)) ([a98fe29](https://github.com/chaotic-ground/ambeson/commit/a98fe29ef01d810f63fbe951b89abdb905bfe12b))

## 0.1.0 (2026-12-21)


### Features

* build JSON strings, arrays and objects ([#13](https://github.com/chaotic-ground/ambeson/issues/13)) ([f95656e](https://github.com/chaotic-ground/ambeson/commit/f95656e1f8024c3a63b93412ec0f15de4ea2a617))
* parse jq-style paths ([#14](https://github.com/chaotic-ground/ambeson/issues/14)) ([6ecdf62](https://github.com/chaotic-ground/ambeson/commit/6ecdf626e105211aec179922334a34c7f5190284))
* read strings, numbers, booleans, keys and items ([#17](https://github.com/chaotic-ground/ambeson/issues/17)) ([734b51c](https://github.com/chaotic-ground/ambeson/commit/734b51c6b2f62b6d1b50aa164480f582c3dda6ee))
* read values with a portable awk parser ([#16](https://github.com/chaotic-ground/ambeson/issues/16)) ([2fc4c05](https://github.com/chaotic-ground/ambeson/commit/2fc4c0544bb21ff23ac407e66e6d4bfd01fe1c2d))
* use jq when it is installed ([#19](https://github.com/chaotic-ground/ambeson/issues/19)) ([9c89ce4](https://github.com/chaotic-ground/ambeson/commit/9c89ce41d95b9e1dfb50ac9b4ebc993c2319304b))


### Bugfixes

* escape backspace and form feed as \b and \f ([#15](https://github.com/chaotic-ground/ambeson/issues/15)) ([e348b80](https://github.com/chaotic-ground/ambeson/commit/e348b80e0623e48ba07eaddaa7f461c685e9524b))


### Performance

* re-encode only the requested value in the awk parser ([#18](https://github.com/chaotic-ground/ambeson/issues/18)) ([5782aed](https://github.com/chaotic-ground/ambeson/commit/5782aede69743c572d1e21a0559614d8155c5d5f))
