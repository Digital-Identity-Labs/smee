# Changelog
All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.8.3] - 2026-12-22

Breaking native code out into `SmeeNative`

### Improvements
- Rust code has been removed and migrated to the `SmeeNative` package, which will hopefully
  make maintenance and updates for that code easier (the precompilation is awkward). SmeeNative
  is currently a required dependency of Smee (as it's used by the default XML backend) so you don't need to add it to your application's list of dependencies. If we ever get a pure Elixir
  XML backend this might change.
- Tweaks to dependencies (no Rustler, environments for others fixed)

## [0.8.1] & [0.8.1] - 2026-12-05

Embarrassingly quick patch release

### Fixes
- The improved way to find bundled `priv/` resources introduced in 0.7.0 did not work when Smee was packaged, only when
  run from a remote git or from local sourcecode. This release tries again using Erlang's `:code.priv/1` function.
- It also helps if I *include them in the package* (switched to explicit file inclusion in 0.8.0)

## [0.8.0] - 2026-12-05

A rewritten XML processing backend, at last! 🎉

### New Features
* The various backend options for tidying, verify and validating XML, applying stylesheets and extracting reports have been
  replaced by a single `Smee.XMLProcessor` module, used by the various user-facing modules such as `Smee.Metadata`, `Smee.Security` and
  `Smee.Extract`. There are various XMLProcessor backends, and the active backend can be selected with a global configuration setting
   or (only sometimes at present) by passing an option. You do not need to change anything in your code to use the new backends.
* `Smee.XMLProcessor.Uppsala` is the new default XML backend, and is based on the excellent new Rust libraries Uppsala and Bergshamra by
   [Kushal Das](https://github.com/kushaldas) at SUNET. Uppsala and Bergshamra are used by PyFF and a few other academic SAML projects. They are actively developed, well-supported and very capable libraries. When using the Uppsala backend no external tools are required, 
   so Smee will work with normal LiveBooks and other systems lacking UNIX tools.
* `Smee.XMLProcessor.LibXMLTools` is an alternative to `Uppsala` that relies on external UNIX tools. It uses the excellent new 
   [Forcola](https://hex.pm/packages/forcola) package to safely manage external tools. 
* `Smee.XMLProcessor.Legacy` is a slight rewrite of the original XML backends in Smee - it uses the same tools as LibXML, but is deprecated and
  will be removed in a future version of Smee (after 0.10 I expect)
* A few other experimental backends are included. These are all under-development and may be dropped in future releases.
  Do not use in production!
  * `Smee.XMLProcessor.ERPC` will use the specified remote node for XML processing
  * `Smee.XMLProcessor.Service` will use a local or remote GenServer process to handle XML
  * `Smee.XMLProcessor.HTTP` will make HTTP calls to a suitable web server for XML processing
  * `Smee.XMLProcessor.Null` will politely fail to do anything at all
* `Smee.Metadata` has two new functions for listing entity IDs, `Smee.Metadata.list_entity_ids/2` and `Smee.Metadata.list_entity_ids!/2` 
* `Smee.Extract` also has two new functions for listing entity IDs but you should probably use the new `Smee.Metadata` ones
* A rather basic web service for processing XML is provided in `example_scripts` in the Smee repository. This is
  not for production use, it is just for testing and demonstrating the `Smee.XMLProcessor.HTTP` backend.

### Possibly Breaking Changes
* MDQT and Java tools for XML verification and validation are no longer used by Smee. A new XMLProcessor backend that uses
  Java commandline tools may be added in a future Smee release if there's any demand but MDQT will not return   
  as a backend unless I can rewrite it in Rust - it was unbearably slow to shell out to. I don't know of anyone who 
  actually uses them with Smee but if you do then please let me know.
* The default XMLProcessor backend is now `Smee.XMLProcessor.Uppsala`, which uses a Rust NIF to process XML. This may 
  change the memory usage of Smee, and temporarily causes larger amounts of RAM to be used by the BEAM process.

### Fixes
* Compiling `Rambo` again on modern Macs is no longer required if using the new XML backends, thank goodness.

### Improvements
* You no longer need to specifically compile `Rambo` on Apple Silicon Macs (M1 and later CPUs) unless you configure Smee
  to use the `Legacy` backend.
* Tests should run a little more quickly and the HTTP cache for large live metadata files is warmed before running tests
* Test output is clearer: messages while starting, and log output is hidden so the nice green dots aren't interrupted.

### Deprecations
* The `Smee.XMLProcessor.Legacy` backend is deprecated, as the `Rambo` package it relies on is unmaintained and does not
  compile properly on modern Macs. It is only provided as a temporary fallback option in case the two new supported backends
  (Uppsala and LibXMLTools) do not behave as expected.

### Known Issues
* There is currently no precompiled NIF for musl/Alpine Linux. You may be able to compile it in-place by setting the env variable `UPPSALA_BUILD=true` before running `mix`. Patches or suggestions welcome - I'm baffled. See [issue 101](https://github.com/Digital-Identity-Labs/smee/issues/101)

## [0.7.0] - 2026-07-xx

### New Features
* `Metadata.stream_entities!/2` is a new function that handles errors in the same way the old 
  `Metadata.stream_entities/2` did. `Metadata.stream_entities/2` *should* now skip any entities with problems.

### Possibly Breaking Changes
* Minimum version of Elixir is now 1.19

### Fixes
* Metadata files with the rare `xmlns:ns8="http://refeds.org/metadata"` namespace definition can be parsed
* Metadata files with the rather clever `oidcmd: "urn:mace:shibboleth:metadata:oidc:1.0"` namespace definition can be parsed
* Smee should now work when compiled into a release and then wrapped by `Burrito`.
* Req 0.6+ requires the `compressed: true` option, and Smee requires Req 0.6+
* SIR federation parsing issue has been fixed, I think.

### Improvements
* XML Schema now include OIDC extensions to SAML Metadata
* Tests have been added to check compatibility with CAS, ADFS SecExt and OIDC entities in SAML metadata
* Replace Earmark with MDex in tests for Markdown validation
* Hopefully prevent `Metadata.stream_entities/2` from raising/crashing if it hits entity parsing errors, and add new 
  `Metadata.stream_entities!/2` which *does* raise, but hopefully doesn't cause exits. 

## [0.6.0] - 2026-01-27

Mostly a bugfix release, Elixir 1.19 compatibility, and a couple of minor features needed for a project. 

### New Features
* Tags, fedid, local and bilateral options are now available on Sources, Metadata and Entity structs, and are inherited 
  between them.
* Fedid (string) can be used to carry a name or tag for a federation
* Local (boolean) indicates that all entities are managed/owned by the local institution
* Bilateral (boolean) indicates that entities are not from a proper federation-managed source 

### Fixes
* Fixes and improvements to tests
* Better, type-safe handling of exception messages
* Fixed compiler warnings from Elixir 1.19
* There should be no module-attribute compiled regexes now, to make Erlang 28+ happy and avoid the deprecation in Elixir.

### Improvements
* Dependencies have been updated. Req has changed exception behaviour, causing a breaking change, see below.
* Now developed with Elixir 1.19 and Erlang 28 by default, older versions *should* still work
* No longer grumble about metadata with a 'text/xml' MIME type to avoid STDERR noise and pedantry

### Breaking Changes
* Req new returns its own Exception types rather than Mint exceptions, so when it returned a Mint.TransportError,
  it now returns a Req.TransportError, and so on. This may break code that expects the Mint exceptions.
* Removed deprecated Publish functions (from the earliest releases of Smee) such as stream, aggregate, xml, etc.

## [0.5.1] - 2025-01-11

A bugfix release

### Fixes
- New `renater` namespace has been included - this appeared early in January 2025 and prevented parsing of 3 federations
  (there are possibly better long-term solutions than reactively adding new namespaces to Smee, hopefully this sort of
  problem can be avoided in the future with some smarter code in Smee)
- The Extract module could not list entity attribute types and values if more than one value was present, now it can. 
- The Security module began failing with the latest 1.3.6 `xmlsec1` *but only with the Mac Homebrew packaged version*. Using a hyphen
  pseudo-filename while piping XML stopped working, at least for me, when using Homebrew's package. This has been worked-around
  in Smee and should continue to work with all versions of `xmlsec1` ([GH issue](https://github.com/lsh123/xmlsec/issues/863))
- Exceptions that occur while parsing metadata should not now cause their own exceptions
- Problems caused by open file limits should now cause a warning about open file limits to be shown

## [0.5.0] - 2024-08-13

New, much bigger Publish module with new output formats and features.

### New Features
- Publish module has new output formats: CSV, DiscoFeed, markdown, THISS discovery, and two new formats
  for use with [Little Disco](https://github.com/Digital-Identity-Labs/little_disco)
- API has changed for Publish, but previous functions will continue to work for awhile, deprecated.
- Publish Formats can be written to disk directly as either single aggregated files or individual records
- :saml format now supports both aggregates and MDQ-style records
- Files can have MDQ/LocalDynamic style aliases generate automatically
- :index files can now have entity names included
- The :disco format should generate files compatible with the Shibboleth DiscoFeed
- The :thiss format should hopefully mimic the files used by THISS software such as Seamless Access
- The :markdown and :csv formats are suitable for publishing simple tables into documents
- :udisco is an experimental more efficient alternative to DiscoFeed, only used by [Little Disco](https://github.com/Digital-Identity-Labs/little_disco)
- :udest is also for [Little Disco](https://github.com/Digital-Identity-Labs/little_disco) and provides SP information

### Improvements
- Another XML namespace was discovered in the wild
- Recent Req versions will no longer complain about Accept header case
- Tests will now run on Github's CI service
- The Smee git repository now has a few ready-to-run example scripts
- Smee now has over 1100 tests

## [0.4.1] - 2024-17-03

A bug-fix released after testing with an updated collection of SmeeFeds test data: Smee is now tested with 66 federations. 

### Fixes
- XMLMunger can now cope with unusual namespaces better: this fixes an error when streaming entities from CAFE (and possibly others)
- Entity metadata IDs (rather then Entity IDs) have been fixed
- Non-compliant validUntil dates that lack a timezone offset will be processed as UTC now with a warning rather than an exception.
- Tags should now be unique (previously passing atoms and strings could lead to duplicates)
- Additional namespaces found in the wild during testing have been included
- Signatures are now properly removed (or at least, more often removed) before streaming
- Excess line endings are removed from pre-processed XML
- Streaming can cope with embedded EntityDescriptor groups

## [0.4.0] - 2024-02-05

### Breaking Changes
- XML in Metadata structs is now back to being the original metadata, with comments, signatures, etc.

### New Features
- Smee now uses its own cache directory for downloaded files, and that cache can be purged with `Smee.Sys.reset_cache/0`
- Sources, Metadata and Entity structs now have tags, and `tag/2` and `tags/1` functions to get and set them. Tags are inherited.
- Sources have optional `id` and `fedid` keys to help manage them in larger applications
- Source, Metadata and Entity structs are now truncated for `inspect`, omitting data and parsed XML, for easier debugging
- Source, Metadata and Entity structs can now be interpolated and printed in strings, showing a type and unique URI 
  (format may change in future releases)
- Source, Metadata and Entity structs now have `Jason`-compatible JSON export
- `Smee.Fetch.warm/2` will download a list of sources concurrently and warm the HTTP cache
- `Fetch.probe/1` will return last-modified and etag information from a Source
- You can add a Smee-optimised version of SweetXML's xpath sigil to your own projects with `Smee.Sigil`
- Entity now has functions to extract more information: `registration_authority/1`, `registered_at/1`, `categories/1`,
  `category_support/1` and `assurance/1`.
- New filters: `entity_category/3`, `entity_category_support/3`, `tag/3` and others
- Since `Smee.Metadata.xml/1` now returns the original XML, `Smee.Metadata.xml_processed/2` has been added to return
  tweaked versions of the XML. Presently only one processing option is available, `:strip`, which removes comments, etc.
- `Smee.Entity.id/1` and `Smee.Entity.transformed_id/1` as helpers for getting an entityID

### Improvements
- Speed improvements: processing Metadata into Entity structs is now twice as fast
- A few more metadata namespaces have been added to the default list
- Publishing aggregated metadata now has configurable validUntil dates. 
- `Fetch.fetch!/2` and `Fetch.local!/2` now have `Fetch.fetch/2` and `Fetch.local/2` equivalents.
- XML processing and searching has (hopefully) been optimised, some code was ported back from `SmeeView` for wider use.

### Fixes
- Should now work with OTP26 and Elixir 1.16.0 
- Hopefully compatible with recent versions of `xmlsec1`, which has changed its behaviour and commandline options.
- All known XML namespaces were being added to all metadata, now single entity XML should only include relevant namespaces.
- `validUntil` can now be set in XML when publishing single entity metadata
- XML in Metadata structs, and returned by `Smee.Metadata.xml/1`, is now identical to the input XML, which no longer 
  breaks verification with certificates. 

### Other Changes
- Namespaces in Metadata are now in alphabetical order, after the default namespace
- Updated dependencies, and hopefully loosened them for better integration compatibility with other apps 
- Published aggregates do not include a validUntil date by default now, it must be set.
- Temporarily includes a copy of [EasySSL](https://github.com/CaliDog/EasySSL)


## [0.3.0] - 2023-05-04

### Breaking Changes
- `Smee.Transform.strip_comments` has been removed because comments are now *always* removed from Metadata structs

- Metadata type is now set automatically
- All comments are removed from metadata when a Metadata struct is created


## [0.2.0] - 2023-04-15
XML storage and publishing bugfixes and small improvements, plus some breaking API changes

### Breaking Changes
* All functions in `Publish` have been renamed (they've lost their "to_", and sizes are "estimated_x_size")

### New Features
- Metadata and Entity modules have a `validate!/1` function to check XML schema compliance
- Metadata and Entity modules have `expired?/1` and `check_date!/1` functions
- A Mix task for installing the default backend requirements on Macs (via Homebrew) and Linux
- Code of Conduct document added
- Certificate fingerprints are converted to the correct format automatically (if they are valid sha1 hashes at least)

## Fixes
- Entity XML is now stored with namespaces and processed with xmerl in a namespace-aware way. This fixes problems with
  other libraries (specifically SmeeView) that were using xpath and not getting consistent results.
- Backends no longer output messages to stderr on terminal (tests look **much**) nicer now
- Basic documentation for Security module
- Published XML aggregates are now smaller and tidier
- EntityDescriptor end tags should now match the start tags

### Changed
- Tweaks to Readme.md
- Refactored XML pre-processing code, added XmlMunger module
- Moved private XML munging code from Publish and Metadata to XmlMunger to make it testable
- Optional federation-compatibility tests (run with `mix test --only compatibility`)
- EntitiesDescriptor and EntityDescriptor are now flat, one-line tags
- More namespaces are available


## [0.1.0] - 2023-04-11
Initial release

[0.8.3]: https://github.com/Digital-Identity-Labs/smee/compare/0.8.2...0.8.3
[0.8.2]: https://github.com/Digital-Identity-Labs/smee/compare/0.8.1...0.8.2
[0.8.1]: https://github.com/Digital-Identity-Labs/smee/compare/0.8.0...0.8.1
[0.8.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.7.0...0.8.0
[0.7.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.6.0...0.7.0
[0.6.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.5.1...0.6.0
[0.5.1]: https://github.com/Digital-Identity-Labs/smee/compare/0.5.0...0.5.1
[0.5.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.4.1...0.5.0
[0.4.1]: https://github.com/Digital-Identity-Labs/smee/compare/0.4.0...0.4.1
[0.4.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.3.0...0.4.0
[0.3.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.2.0...0.3.0
[0.2.0]: https://github.com/Digital-Identity-Labs/smee/compare/0.1.0...0.2.0
[0.1.0]: https://github.com/Digital-Identity-Labs/smee/compare/releases/tag/0.1.0
