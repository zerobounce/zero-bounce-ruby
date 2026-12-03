# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [3.2.0] - 2026-12-03

### Added

- `validate` takes `await_domain_info:` (strict boolean, sent as `await=true|false` only when given, on GET and POST, never on `validate_batch`). It only takes effect with `domain_info: true` and can add up to about 30 s; keep the HTTP timeout at 60 s or more (the default read timeout is 120 s).
- The validate result (and each `validate_batch` row) can carry `domain_detected_services`: `nil`, or an object with `integrations` and `services` lists of `{"name", "key", "category"}` string entries. Its type is checked like every other documented field; a wrong type is an `ApiResponseError` with status 200.

### Fixed

- The README and documentation now document `domain_website_exists` (`"true"`, `"false"` or `"unchecked"`) and `domain_registrant_company_name` (the company name, `"not_found"` or `"unchecked"`).

## [3.1.0] - 2026-11-15

### Changed

- Repository only: `gemfiles/ruby_3.0.gemfile.lock` is regenerated on Ruby 3.0 with Bundler 2.4.22 (as its Gemfile says): rest-client is gone, addressable is 2.9.2 (GHSA advisories fixed in 2.9.1), and public_suffix stays on 6.0.2, which Ruby 3.0 can install (7.x needs 3.2).
- **Behaviour change:** a body that is only message keys (`error`, `message`, `error_message`, `Message`, `Error`, `detail`; no `success`) and an empty `{}` are now an `ApiResponseError` with status 200 on every typed call (validate, validate_batch, credits, api_usage, activity, score_email, file send/status/delete for all three families, finder, domain search, send_evaluated_file, S3/SFTP jobs, list_s3_files, list-evaluator send). Before, only `guessformat` treated a message-only body as an error and `{}` was returned as a result. Unchanged: validate's greylist `{"Message": "..."}`, the filters calls, `get_list_evaluator_result`, all Inbox Placement calls, Warmup.
- **Behaviour change:** `validate_file_send` no longer sends `has_header_row` unless given (it defaulted to true and was always sent); `scoring_file_send` now defaults to `false` (as Java 3.1.0), was `true`.
- **Behaviour change:** `validate_batch` omits `ip_address` for rows without one (was `null`) and accepts `nil` for `ip_addresses`.
- **Behaviour change:** a `success` of `0`, `"0"`, `"false"` in any case is a failure.
- **Breaking:** the SDK no longer depends on rest-client; HTTP goes through Ruby's built-in `Net::HTTP` (no runtime dependency). An HTTP error status now raises `Zerobounce::ApiResponseError` with the status in `#status_code` (a `RuntimeError`), where up to 3.0.1 the validation client raised `RestClient::NotFound`, `RestClient::Forbidden` and so on (`#http_code`). Code that rescued `RestClient::ExceptionWithResponse` must rescue `ApiResponseError` (or `RuntimeError`). 3xx statuses are still not followed and raise with their status. Public method signatures are unchanged.
- Timeouts are explicit: open 30 s, read 120 s (write 120 s). Multipart uploads are built by the SDK; the file name is sent as raw UTF-8 with `"` as `%22` and CR/LF removed.
- Removed the `rest-client` gemspec dependency (and with it mime-types, http-cookie, netrc, domain_name, unf); regenerated `Gemfile.lock` and `gemfiles/ruby_3.0.gemfile.lock`; the `addressable` floor is now `>= 2.9.1` (the floor lockfile moves from 2.9.0 to 2.9.2, clearing its advisories).
- The README states the minimum Ruby (3.0, as the gemspec); CONTRIBUTING separates the development Ruby (3.4) from the supported floor. `.ruby-version` is 3.4.12 (was 3.2.1, end of life). The test image base is pinned by digest, and Dependabot keeps it current.
- The publish workflow checks the tag out by name in the test and publish jobs and stops unless it is the commit validate-tag checked; the tag input reaches shell steps only through env, publishes are serialised, and the RubyGems credentials step no longer names an API-token secret (publishing is trusted publishing only). The `release` environment is on the publishing job only.

### Removed

- `RESTCLIENT_LOG` / `RestClient.log` no longer apply; the SDK does no HTTP logging (it never enables `Net::HTTP` debug output). README says so.

### Fixed

- **Behaviour change:** a request is never re-sent by the HTTP layer. Before, Net::HTTP silently re-sent an idempotent GET/PUT/DELETE once after an EOF or reset (a billable `validate` could be charged twice); now `max_retries` is 0 and the failure raises `ApiResponseError` (status 0).
- A gzip body sent anyway must be a complete stream (a missing trailer is an error, status 0), and the decode error no longer carries the Zlib error as `#cause` (its message could quote the raw body, key included).
- A list-form `Content-Length` (`50, 50`) is checked like a single value; differing values are an error (status 0).
- **Behaviour change:** the Inbox Placement Tester calls other than `delete_inbox_placement_test` now raise `ApiResponseError` ("Empty response from ZeroBounce (HTTP 204)") on an empty 2xx body; before they returned nil as a success. DELETE still treats an empty 2xx as success.
- **Behaviour change:** `list_filters(use_post:)` is a strict boolean (`'false'` is false, `'junk'` raises); before any truthy value posted.
- **Behaviour change:** `add_filter` / `delete_filter` require non-blank Strings, `rule` of allow or block and `target` of email, domain, mx or tld (as the Python SDK).
- **Behaviour change:** the six Email Finder / Domain Search `*_file_status|get|delete` calls refuse a nil, blank or non-String `file_id` before sending.
- **Behaviour change:** every `*_column` (Email Finder, Domain Search, List Evaluator, including first/last/middle/full name columns) uses the integer-of-1-or-more check; `[1]`, `{}`, `1.5`, `'2x'` raise ArgumentError instead of NoMethodError or being sent.
- **Behaviour change:** Inbox Placement Tester: `list_inbox_placement_tests` requires Integer `page` >= 1 and `page_size` 1-100, `status` running/finished, strict YYYY-MM-DD `created_after`/`created_before`; `create_inbox_placement_test` requires a String name, Integer `test_type`, String `sender_email`, https `webhook_url`, Array ids/providers; unknown option keys raise ArgumentError (before they were dropped silently). `set_inbox_placement_webhook` requires an https URL.
- **Behaviour change:** the S3/SFTP file jobs raise on unknown option keys (e.g. `remove_duplicate`), and require a String `file_name` and an http(s) `return_url`; `export_s3_file` / `export_sftp_file` require a String `file_id`; `list_s3_files` rejects a non-String `bucket`/`search`.
- Warmup `statistics_per_day` checks dates strictly (2026-02-30 is refused); `from_address` and the other required values must be Strings; `add_sending_account` warns about an unknown top-level option.
- `api_usage` raises SDK messages ("Invalid parameter: start_date must be a date", "Empty parameter: ...") and refuses a start date after the end date, instead of the "strftime method not found" text.
- Message lists (`{"Message":["a","b"]}`, 400 `{"message":["x","y"]}`, `errors[].error` lists) are joined with a line break instead of showing the first entry; a non-string `error` is never shown as a Ruby inspect (lists joined, objects give "ZeroBounce returned an error with no message text.").
- Wrong argument types and nil/blank required values (`domain: 5`, `middle_name: 5`, `validate(nil)`, `activity(nil)`, `score_email(nil)`, file ids, `validate_batch(['a'], nil)`, `timeout: [1]`/`true`/`5.5`/`'abc'`, `send_stream(nil, nil)`, columns) raise the SDK's `ArgumentError` before anything is sent, with "Empty parameter: x" / "Invalid parameter: x ..." texts as in Python 3.1.0. `validate_batch` raises real messages instead of a bare "ArgumentError".
- `timeout` must be a whole number of seconds in range.
- `spec/mock_spec.rb` no longer reads `ZEROBOUNCE_API_KEY`; the seven `*-incorrect-api-key` cassettes (a Cloudflare 1020 block) are renamed `*-cloudflare-block`, and WebMock specs cover the API's real invalid-key answer.
- A gzip-encoded 200 cut short of its `Content-Length` read as a success on most calls (Net::HTTP decompresses and drops `Content-Length`). Requests now send `Accept-Encoding: identity`, the raw byte count is checked against `Content-Length`, and a short or chunked-then-cut body is an error with status 0 on every call, Warmup included.
- A refused connection raised a raw `Errno::ECONNREFUSED` and a cut chunked body `RestClient::ServerBrokeConnection`. Every transport failure (refused, reset, DNS, timeout, TLS, truncation) now raises `ApiResponseError` with `#status_code` 0 and a key-redacted message, on every call including Warmup.
- A file name containing a quote or CR/LF corrupted the multipart `Content-Disposition` header. Upload stream read failures (`*_send_stream`) raise `ApiResponseError` before anything is sent.
- **Behaviour change:** the four getfile downloads (`validate_file_get`, `scoring_file_get`, and their file-option variants) and Warmup `download_seeds` / `download_statistics` no longer return a JSON answer as file content. A body that, after an optional byte-order mark and white space, is any JSON object or array (`[1,2]`, `{"foo":1}`, BOM + `{"success":false,...}`) now raises `ApiResponseError` with the HTTP status; before, only objects with an error-shaped key were caught by getfile, and a BOM hid the JSON from both. A `Content-Type` of `application/json` or any `*/*+json` (`application/problem+json`) is an error whatever the body, where before only a type containing `application/json` was. The error carries the API's message, never the file content.
- `validate` and every `validate_batch` row require `address` and `status` as JSON strings, and each `validate_batch` row must be a JSON object: a 2xx result where either is missing, `null` or another JSON type raises `ApiResponseError` with `status_code` 200 ("ZeroBounce returned JSON of an unexpected shape: ..."). The greylist answer `{"Message": "..."}` is still returned as the result, and an unknown `status` string is kept. Up to 3.0.0 such a body was returned as the result. The other fields of these Hash results are passed through as sent.
- A 2xx body that is strict JSON but the wrong shape for the call (`0`, `"x"`, `null`, `true`, an array where an object is expected, an object where `list_filters` expects an array, an `errors` entry that is not an object) raises `ApiResponseError` with `status_code` 200 on every `Zerobounce` call. Up to 3.0.0 it was returned as the result, or raised a raw `TypeError` / `NoMethodError`. `list_s3_files` accepts a bare array or an object with a `files` array. `credits` raises the same error when `Credits` is missing, `null` or not an integer (`true`, `5.5`, `"abc"` or `"5.0"`); it returns the Integer for `Credits` sent as a JSON string (`"-1"`, `"12345"`, as the live API sends it) or as a JSON integer (`2375323`, as zerobounce.net's example shows). Up to 3.0.0 it returned 0 for a missing or non-numeric value, read `"5.0"` as 5 and raised `NoMethodError` for an array.
- A blank 2xx body (spaces, tabs or newlines only) on a `Zerobounce::Warmup` JSON call or an Inbox Placement call raises `ApiResponseError` with `status_code` 200: it is not JSON. Only a 204 or a 200 with no body at all is an empty success (`nil`). Up to 3.0.0 a blank body was returned as `nil` too.
- Every JSON call (the client, the raw-JSON, Inbox Placement and list evaluator calls, and `Zerobounce::Warmup`) parses a response body as strict RFC 8259 JSON: the body is checked first, untrimmed, by a small validator (`Zerobounce::StrictJson`; only space, tab, CR and LF may surround the value), then parsed with `allow_nan: false`. A body that is not strict JSON is an `ApiResponseError` with `status_code` 200. Up to 3.0.0 `JSON.parse` accepted `/* */` and `//` comments, and with some json versions other non-JSON (such as `\x41` escapes), so `/*c*/{"a":1}` on a 200 read as a success on 72 of 78 calls, Warmup included.
- `validate_file_send_stream` and `scoring_file_send_stream` work again. From 2.0.1 to 3.0.0 they raised `ArgumentError` ("File path must be under the current directory") whenever the system temp directory is outside the current directory, as it usually is: they wrote the content to a Tempfile in the system temp directory and uploaded its path, which the path check added in 2.0.1 rejects. 2.0.0 was not affected. The content is now uploaded from memory under the given `file_name` (2.0.0 sent the temp file's random name); file paths passed to `validate_file_send` and the other upload methods are still checked as before.
- A response whose body is cut short (the connection closes before `Content-Length` bytes arrive) raises `Zerobounce::ApiResponseError` with `status_code` 0 on every request, including the result-file downloads and `Zerobounce::Warmup`. Up to 3.0.0 Net::HTTP returned the bytes that had arrived, so a truncated result file or JSON body after a 200 header was returned as a success.
- `Zerobounce::Warmup#download_seeds` and `#download_statistics` raise `Zerobounce::ApiResponseError` (with the HTTP status) for a JSON object or array under a CSV content type (such as `text/csv` with `{"error": "..."}`). Up to 3.0.0 only a JSON content type was rejected, so that body was returned as the CSV text.
- `Zerobounce::Warmup#download_seeds` and `#download_statistics` raise `Zerobounce::ApiResponseError` (with the HTTP status) for an HTML page on a 200, such as a proxy's "Access denied" page, as the Python SDK does. Up to 3.0.0 the page was returned as the CSV text.
- An HTML page on a 200 (such as a proxy's "Access denied" page), or a JSON content type with a body that does not parse, raises `Zerobounce::ApiResponseError` with `status_code` 200 from every request method, as the Python and PHP SDKs do; so does any other non-JSON body from the calls that answer in JSON. Up to 3.0.0 `validate_file_send`, `scoring_file_send` (and their `_stream` forms), `send_email_finder_file`, `send_domain_search_file`, `email_finder_file_status`, `email_finder_file_delete`, `domain_search_file_status`, `domain_search_file_delete`, `send_list_evaluator_file`, `send_evaluated_file` and `list_s3_files` returned an HTML or other non-JSON body as a successful `String`; `validate_file_check`, `validate_file_delete`, `scoring_file_check` and `scoring_file_delete` raised a plain `RuntimeError` with no status for an HTML page, and `JSON::ParserError` for a JSON content type with a body that does not parse.
- Every `Zerobounce::Warmup` method that answers in JSON raises `Zerobounce::ApiResponseError` with `status_code` 200 for a `text/html` response, even when its body parses as JSON, as the client and the Python SDK do. Up to 3.0.0 such a body was returned as the result.
- `Zerobounce::Warmup#add_sending_account` parses `ignore_conflict` strictly, as the client parses its boolean options: `true`/`false`, `'true'`/`'false'` (any case) and `1`/`0` are accepted, and anything else raises `ArgumentError` before a request is sent. Up to 3.0.0 any truthy value was sent as `true`, so `ignore_conflict: 'false'` sent `true`. `ignore_conflict: nil` now leaves the field out (3.0.0 sent `false`).
- `Zerobounce::Warmup#add_sending_account` sends the documented ZeroBounce Managed fields: `email_content` takes `company_name`, `company_website`, `company_description`, `types_of_emails` and `example_email`, and `managed_sending` takes `weekdays_only`, `timezone`, `timezone_offset` and `warmup_start_date`, as the Python SDK and the API docs have them. Up to 3.0.0 it dropped `company_website`, `company_description`, `example_email`, `weekdays_only` and `timezone` without a word and sent `industry`, `website` and `daily_limit`, which the API does not read. The old `website` key is still accepted and sent as `company_website`; `industry`, `daily_limit` and any other unknown key are left out, as unknown keys always were, but now with a warning that names the documented fields. `weekdays_only` is parsed strictly (`'false'` is false; anything that is not a boolean raises `ArgumentError`), `timezone` must be a String, and `timezone_offset` takes fractional hours (-11 to 14, e.g. `3.0`), which 3.0.0 rejected; it must be an Integer or a finite Float (a String, `NaN` or `Infinity` raises `ArgumentError`).
- `Zerobounce::Warmup` raises `Zerobounce::ApiResponseError` with `status_code` 0 and a redacted message when a request times out (a read or open timeout). Up to 3.0.0 every Warmup method raised `NoMethodError` ("undefined method 'headers' for nil") instead.
- `validate_file_send` (and `validate_file_send_stream`) take `ip_address_column:` and `remove_duplicate:`, and `scoring_file_send` (and `scoring_file_send_stream`) take `remove_duplicate:`; each is sent only when given, `remove_duplicate` parsed strictly like the other booleans. Up to 3.0.0 neither documented field could be sent.
- **Behaviour change:** `validate_file_send` sends `first_name_column`, `last_name_column` and `gender_column` only when given, as the other SDKs do. Up to 3.0.0 it sent `first_name_column=2`, `last_name_column=3` and `gender_column=4` on every upload that did not set them, so any file with a second, third or fourth column had those mapped as first name, last name and gender. Pass them explicitly (`first_name_column: 2, last_name_column: 3, gender_column: 4`) to keep the old mapping. `email_address_column` (1) keeps its default; `has_header_row` is no longer sent by `validate_file_send` unless given (see above).

- Every documented field of every typed call has its JSON type checked, not only `Credits` and the `address` and `status` of `validate` and its batch rows. The calls are `validate`, `validate_batch` (each row and each `errors` entry), `api_usage`, `activity`, `score_email`, the file status, send and delete calls of every file family, `guessformat`, `find_domain`, `find_email` and the list evaluator. A field that arrives with another JSON type (such as `"score": "abc"`, `"email_batch": 5`, `"errors": 5`, `"processed_at": 5` or `"mx_found": 5`) raises `Zerobounce::ApiResponseError` with status 200, and `null` is accepted for every optional field. Up to 3.0.0 those fields were returned as results. The answers are still the Hashes the API sent.

- A finder or domain search body made only of message keys whose message is null, blank or not text raises `Zerobounce::ApiResponseError` with status 200 ("Request failed" when there is no text), as one with a text message already did. Up to 3.0.0 `{"message": null}` was returned as a result, and so was `{"message": ["..."]}`.

### Security

- Redaction is case-insensitive for non-ASCII letters (`É9` for `é9`) and the short-secret whole-token rule applies only at the secret's alphanumeric edges (`!ab` is masked in `key!ab`).
- **Behaviour change:** every base URL (`api_root_url`, `bulk_api_root_url`, `bulk_root_url`, `list_evaluator_root_url`, `inbox_placement_root_url`, the `ZEROBOUNCE_*_URL` variables, and `Warmup.new`'s `base_url`) is now parsed and refused with an `ArgumentError` at configuration unless it is an absolute https URL with a valid host and port, no userinfo, no whitespace/control/format characters and no backslash. Before, a prefix test let `https://api.zerobounce.net@evil.example/v2` send the API key to evil.example, and `https://exa mple.com` failed only at call time. The same check runs again on every send, including the bulk/S3 roots, the Inbox Placement Tester and Warmup.
- Redaction is case-insensitive (API key, Warmup key, SMTP password) in messages, `inspect` and `full_message`, and also decodes HTML entities (`&#100;`, `&#x64;`, `&#39;`, `&quot;`) and backslash-escaped quotes (`\'`) before deciding that a text still holds a secret.
- **Behaviour change:** an API key is refused (`ArgumentError`, global config, `Client`, `with_api_key`, `Warmup`) if it holds whitespace of any kind, control or Unicode format characters anywhere ("api_key has whitespace, control or invisible characters"), or any non-ASCII ("api_key has characters that cannot be sent in an HTTP header"). Before, only surrounding ASCII whitespace and C0/DEL were refused.
- A secret shorter than 8 characters is masked only as a whole token (not touching a letter or digit), so an SMTP password `p` no longer turns "Failed to open" into "Failed to o***en". Secrets of 8 or more characters are masked wherever they occur.
- Confirmed: nothing in `lib` writes request lines (the RestClient log is gone with the Net::HTTP migration), and `ApiResponseError` carries only a redacted message and status, no response body or object.
- Redaction is closed under encoding. After the known spellings of the API key, the Warmup key and the SMTP username and password are masked, every error message is decoded up to four layers deep (the SDK's own request encoding plus three echo layers), in any order (URL-decoding, `+` as a space, JSON unescaping including `\/` and `\uXXXX`); if any decoded view still holds a secret, the message is replaced by "ZeroBounce returned an error; the response body was omitted because it contained a credential." (`Zerobounce::ApiKey::CREDENTIAL_OMITTED_MESSAGE`). Up to 3.0.0 a key URL-encoded twice (a server echoing a URL-encoded copy of a form body) came back unmasked, for example from `send_evaluated_file`, the filters and the S3/SFTP jobs.
- No error raised by the SDK carries the API key when a response body quotes it. Messages built from a body (a 2xx `{"error": "Invalid API key <key>"}`, a `{"success": false, "message": ...}`, a batch `"all"` error, an HTML page's title, a result-file download's JSON error) were passed on unredacted on every client method up to 3.0.0; only HTTP error statuses were redacted. `Zerobounce::ApiResponseError` now redacts its message itself (raw, URL-encoded and JSON-escaped forms), so every path that raises it is covered. A body that is not valid JSON no longer keeps the parser's error, which quotes the body, as `#cause` (client and `Zerobounce::Warmup`).
- `Zerobounce::Warmup` also masks the Warmup API key and the SMTP username and password of `test_smtp_configuration` in their JSON-escaped forms (`"` as `\"`, `/` as `\/`, non-ASCII as `\uXXXX`) and URL-encoded with `+` for spaces, in every error built from a response body, as the client now does for its key. Up to 3.0.0 only the raw and `%20`-encoded forms were masked, so a key or password containing `"` came back unmasked when a JSON body quoted it.
- The API key, the Warmup key and the SMTP username and password are also masked in the URL-encoded form of their JSON-escaped text (spaces as `+` and as `%20`, `/` as is or as `\/`, non-ASCII as is or as `\uXXXX`), which a server echoing a URL-encoded copy of a JSON request body returns, and JSON-escaped twice (a JSON error body quoting the JSON request body), on the client and on `Zerobounce::Warmup`. Up to 3.0.0 a secret containing `"`, `/` or `\` came back unmasked in those forms.
- `Zerobounce::Configuration`, `Zerobounce::Client` and `Zerobounce::Warmup` refuse `Marshal.dump` and `YAML.dump` (`to_yaml`): both raise `TypeError` without the key. Up to 3.0.0 the dump contained the API key in clear. `dup` and `clone` work as before.
- No error from `Zerobounce::Warmup` carries the Warmup API key or the SMTP credentials. Up to 3.0.0 every `ApiResponseError` raised for an HTTP error status kept the `RestClient` error as its `#cause`, whose `response.request` held the `API-Key` header (and, for `test_smtp_configuration`, the password in its payload). Errors are now raised with no cause.
- The client no longer re-raises `RestClient` errors for an HTTP error status. Up to 3.0.0 `RestClient::BadRequest` and the like carried the API key in `response.request` (the request URL or payload with `api_key`, and the underlying `Net::HTTP` response its URL). Every such status is now a `Zerobounce::ApiResponseError` with a redacted message, the status in `#status_code` and no cause, so there is no request object to leak.

- The API key is no longer an instance variable of `Zerobounce::Client` or `Zerobounce::Warmup` in plain text: it is held in a masked holder, so `instance_variables`, `instance_variable_get` and `pp` show `[FILTERED]`, as `inspect` already did. Up to 3.0.0 `@apikey` and `@api_key` held the key.

## [3.0.1] - 2026-11-12 (tagged, never published to RubyGems)

### Fixed

- `validate` without an IP address leaves `ip_address` out of the request. 3.0.0 sent a bare `ip_address` parameter with no value. An IP address that is given, including `'0'`, is still sent.
- `send_list_evaluator_file` uploads to `list_evaluator_root_url` (`ZEROBOUNCE_LIST_EVALUATOR_URL`), as `get_list_evaluator_result` already did. 3.0.0 posted to `bulk_api_root_url` + `listevaluator/` and ignored the setting. With the default URLs the request is unchanged (`https://bulkapi.zerobounce.net/v2/listevaluator/`).
- The S3 and SFTP/FTP jobs derive their root from `bulk_api_root_url` after dropping trailing slashes, so `bulk_api_root_url = 'https://host/v2//'` sends them to `https://host/listS3files` instead of `https://host/v2/listS3files`. A `bulk_root_url` that is set is used as before.

### Security

- A `Zerobounce::Warmup` transport error (for example a `SocketError`) no longer keeps the unredacted original error as `#cause`, which `#full_message` prints. Its own message was already redacted; the main client's errors already dropped the cause.

## [3.0.0] - 2026-11-11

### Breaking

- **Breaking:** boolean options are parsed strictly. `true`/`false`, `'true'`/`'false'` (any case) and `1`/`0` are accepted; anything else raises `ArgumentError` naming the option before a request is sent. Up to 2.2.0 any truthy value was sent as `true`, so `activity_data: 'false'` sent `true`. Affects `validate` (`activity_data`, `verify_plus`, `domain_info`, `greylist_processing`), `validate_batch`, `validate_file_send`/`scoring_file_send` (`has_header_row`, `allow_phase_2`), `GetFileOptions#activity_data`, `send_email_finder_file`, `send_domain_search_file`, and the S3/SFTP jobs (`has_header_row`, `remove_duplicates`); a `nil` `has_header_row` on an S3/SFTP job, which 2.2.0 sent as `false`, now raises.
- **Breaking:** an API key with surrounding whitespace or control characters (for example one read from a file with its newline) raises `ArgumentError` before any request, from `Zerobounce.configure`'s key, `Zerobounce.with_api_key` and `Zerobounce::Client.new`, as `Zerobounce::Warmup.new` already did. 2.2.0 sent it as it was.

### Fixed

- `validate` returns the greylist answer `{"Message": "Greylist validation still in progress..."}` as its result (GET and `use_post: true`). 2.2.0 raised `RuntimeError` for it, so `greylist_processing: true` could never be used to pick up a result later.
- A 2xx `{"error_message": "..."}` with no `success` field raises. 2.2.0 returned it as the result, and `credits` returned `0` for it.
- `find_email`, `find_domain` and `guessformat` raise for a body made only of message fields (`detail`, `error_message`, `message`, as well as `Message`); 2.2.0 returned `{"detail": ...}` and `{"error_message": ...}` as results.
- `validate_file_get`, `scoring_file_get` and the email finder and domain search downloads raise `Empty response from ZeroBounce (HTTP 200)` for an empty body instead of returning `""`.
- `validate_file_check`, `validate_file_delete` and the scoring equivalents no longer raise an empty message for `{"error": ""}`; an empty `error` is not an error.
- `Zerobounce::Client#inspect` and `Zerobounce::Warmup#inspect` no longer show the API key.

### Changed

- Errors reported on a 2xx response raise `Zerobounce::ApiResponseError` with `#status_code` set to the HTTP status (usually 200). `ApiResponseError` is now a subclass of `RuntimeError` (it was a `StandardError`), so `rescue RuntimeError` catches these errors as before.
- The license file is named `LICENSE` (it was `LICENSE.txt`), and the gem ships only that one license file.
- The gemspec has a fuller summary and description, and `source_code_uri`, `changelog_uri` and `homepage_uri` metadata.
- Development only (nothing ships to gem users): `benchmark` is a development dependency, because it left Ruby 4.0's default gems and RuboCop needs it.

### Removed

- `Zerobounce::MockRequest` and the `TEST=unit` switch are gone. With `TEST=unit` set in the environment, the gem routed every call through `MockRequest`, which still called the API but skipped the newer response checks in `Request` (HTML pages, empty bodies, `"success": false`, message-only bodies), so an application's own test or CI setup could get different results from production. Nothing in the gem's specs used it.

## [2.2.0] - 2026-11-11

### Breaking

These change behaviour that 2.1.8 callers can rely on. Check each before upgrading.

- **Breaking:** Ruby 3.0 or later is required (`required_ruby_version` was `>= 2.5`, which CI never tested). On Ruby 2.5 to 2.7 the `Zerobounce::Warmup` methods that send query parameters (such as `get_sending_account` and `statistics`) and `list_inbox_placement_tests` with filters raise `ArgumentError` (unknown keyword), and on 2.5 and 2.6 a successful `validate_file_get` or `scoring_file_get` download raises `NoMethodError` (`StringIO#set_encoding_by_bom`); the offline spec suite passes on 3.0. Bundler on an older Ruby keeps resolving 2.1.8.
- **Breaking:** the gem no longer loads a `.env` file, and `dotenv` is no longer a runtime dependency. Up to 2.1.8, building the configuration (on the first `Zerobounce.configure`, `Zerobounce.config` or API call) called `Dotenv.load`, which read `.env` from the process's current directory and copied every variable in it that was not already set into `ENV` - not only the `ZEROBOUNCE_*` ones. The `ZEROBOUNCE_*` environment variables are still read. To keep using a `.env` file, add `dotenv` to your own Gemfile and `require 'dotenv/load'` before the gem is first configured.
- **Breaking:** `validate_batch` returns the whole response Hash (`email_batch` and `errors`) instead of the `email_batch` Array, and an error for one address no longer raises: it is listed in `errors`. An account-level error (HTTP 200 with an error for the address `all`, such as an invalid API key or no credits) still raises. Migrate `Zerobounce.validate_batch(emails)` to `Zerobounce.validate_batch(emails)['email_batch']`, and check `['errors']`.
- **Breaking:** `{"success": false}` on an HTTP 200 raises a `RuntimeError` with the API's message instead of being returned as the result. Up to 2.1.8 `validate_file_check`, `validate_file_delete`, `scoring_file_check` and `scoring_file_delete` returned it (the API answers an unknown file id, and for a while a just-uploaded one, that way); code that tested `result['success']` must rescue instead. The main-API calls apply the same rule.
- **Breaking:** `api_root_url` and `bulk_api_root_url` (and `ZEROBOUNCE_API_URL` / `ZEROBOUNCE_BULK_API_URL`) must be `https://` URLs; anything else raises `ArgumentError` before a request is sent. Up to 2.1.8 an `http://` URL (for example a local mock server) was used as given. The new base URLs below have the same rule. Redirects are no longer followed either: a 3xx raises its `RestClient` exception (such as `RestClient::Found`) with the message `ZeroBounce answered with a redirect (HTTP 302), which is not followed`, where 2.1.8 followed a redirect on a `GET` request (and a 303 on any request).

### Added

- `validate` options `timeout` (3-60 seconds), `activity_data`, `verify_plus`, `domain_info`, `greylist_processing`, `callback_url` and `use_post` (form-encoded `POST /validate`). An option left out is not sent; booleans go on the wire as the strings `true`/`false`. `callback_url` is where the greylist retry posts its result, so it is rejected without `greylist_processing`, and when blank, before any request is sent.
- `validate_batch` options `timeout` (10-120 seconds, sent as a JSON string, the only form the API accepts), `activity_data`, and `verify_plus`.
- `score_email` for `GET` and `POST /scoring`.
- Bulk email finder and bulk domain search (`send_email_finder_file`, `send_domain_search_file` and their status, get and delete calls). `has_header_row` is sent when it is false, and a name column of `0` is sent when passed; `domain_column` must be 1 or more, and the email finder needs `first_name_column` or `full_name_column`.
- The list evaluator: `send_list_evaluator_file`, `get_list_evaluator_result` (on the list evaluator's own base URL, with the file id encoded as one path segment and a blank id rejected before sending) and `send_evaluated_file`, which takes the evaluator's file id as a form field.
- Filters: `add_filter`, `list_filters` and `delete_filter`. Their success is a bare `{"Message": "..."}` body and is returned; an invalid or drained key, which they answer with an HTTP 200 and `{"Error": "..."}`, raises.
- S3 and SFTP/FTP jobs on the bulkapi host **without** `/v2`: `list_s3_files`, `validate_s3_file`, `score_s3_file`, `email_finder_s3_file`, `domain_search_s3_file`, `export_s3_file`, `validate_sftp_file`, `score_sftp_file`, `email_finder_sftp_file`, `domain_search_sftp_file` and `export_sftp_file`. Every job requires `file_name` and `return_url` and raises `ArgumentError` without them (the live API rejects such a job, although its docs list `file_name` as optional for `validate_sftp_file`). `validate_s3_file` and `score_s3_file` take `file_name:` and `has_header_row:` (default `false`) as keywords; the other jobs take them as the first two positional arguments. `export_s3_file`'s `export_bucket` is optional (left out, the export goes to the bucket in your ZeroBounce settings), and so is `export_sftp_file`'s `export_path`.
- The Inbox Placement Tester. The API key goes in an `Authorization: Bearer` header, not a query parameter; bodies are camelCase JSON and unset fields are left out; the listing is `GET /tests`, with `page_size` (1-100), `created_after` and `created_before`; `create_inbox_placement_test` checks `name` (at most 64 characters), `test_type` (1, 2 or 3) and `sender_email` (required for type 1) before spending inbox-test credits; and its errors, reported under `detail`, are raised with that text.
- `Zerobounce::Client`, which holds one API key for `validate`, `credits` and `validate_batch` without touching `Zerobounce.config`, so threads can use different keys. For any other call, wrap it in `Zerobounce.with_api_key(key) { ... }`, which sets a key for the current thread only.
- `Configuration` gains `bulk_root_url` (`ZEROBOUNCE_BULK_ROOT_URL`), `list_evaluator_root_url` (`ZEROBOUNCE_LIST_EVALUATOR_URL`) and `inbox_placement_root_url` (`ZEROBOUNCE_INBOX_PLACEMENT_URL`). `bulk_root_url` is the root for the S3 and SFTP/FTP jobs; left unset it is derived from `bulk_api_root_url` with the `/v2` stripped. The other two are separate base URLs, so overriding `bulk_api_root_url` alone leaves them pointing at the live API.
- `Zerobounce::ValidateSubStatus::AI_AGENT_MAILBOX` (`ai_agent_mailbox`).
- `Zerobounce::Warmup`, a client for the Warmup API. It is a separate product with its own host (`https://warmup-api.zerobounce.net`), its own team-scoped key sent in an `API-Key` header, and all 26 documented endpoints, including the seed-list and statistics CSV downloads.
- `Zerobounce::ApiResponseError`, which carries the HTTP status through `#status_code`. The Warmup client raises it.
- An opt-in live API suite (`ruby -Ilib live/live_api.rb`). It lives outside `spec/`, so `rspec` and CI never load it. Its default tier makes only free calls and submits no job; it spends credits or submits jobs only with `ZEROBOUNCE_LIVE_SPEND=1`, and changes the account only with `ZEROBOUNCE_LIVE_CHANGES=1`.

### Changed

- An HTTP error status still raises the `RestClient` exception for that status (`RestClient::NotFound` and so on, with `#http_code` and `#response`), but its message is now the API's short error text, for example `File not found`, instead of RestClient's status line (`404 Not Found`). An HTML error page becomes a one-line message naming its title.
- Error messages taken from the API have a repeated `Error:` / `[Error]:` prefix removed.
- `find_email`'s `first_name` is optional: without a name the API answers with the domain's format. It is still the first positional argument, so existing calls are unchanged.
- API requests time out after 120 seconds (connect and read; up to 2.1.8 Net::HTTP's 60-second defaults applied).
- Validation-client requests send `User-Agent: ZerobounceRubyGem/2.2.0`, the value of `Configuration#headers[:user_agent]`. Up to 2.1.8 that value was set but never sent, and requests carried RestClient's default user agent.
- The packaged gem contains only `lib/`, `README.md`, the licence files and `CHANGELOG.md`. Up to 2.1.8 it packaged every git-tracked file outside `spec/`, including the CI workflows, `Dockerfile`, the sample CSVs and `documentation.md`.

### Fixed

- `validate_file_check`, `validate_file_delete`, `scoring_file_check` and `scoring_file_delete` returned the raw body as a `String` when the API typed its JSON `application/json; charset=utf-8`, because the content type was compared with `==`; an `{"error": ...}` payload then read as a success. The media type is now matched on its own, ignoring the parameters after the semicolon, on every call.
- An HTML page served with HTTP 200 (such as a Cloudflare "Access denied" page) raises a short error. Up to 2.1.8 it came back as the result: a raw `RestClient::Response` from the main-API `GET` calls, and the page text from the bulk status and delete calls and from `validate_file_get` and `scoring_file_get`.
- An empty or non-JSON body raises a short error, instead of a `JSON::ParserError` or the raw response.
- An empty or blank API key is rejected before a request is sent; up to 2.1.8 only a missing (`nil`) key was.

### Security

- Redirects are not followed, so a 3xx response cannot send the API key to another host.
- Error messages are redacted of the API key the request used - the global one, a `Zerobounce::Client`'s, or one set with `with_api_key` - in plain and URL-encoded form. A low-level error (an unparseable URL quotes the whole query string, key included) is re-raised with the redacted message and without the original attached as `#cause`, which `#full_message` would otherwise print. The `RestClient` exception for an HTTP error status still holds the request, URL included, in `#response`, as it did up to 2.1.8; do not log that object.
- `Zerobounce::Configuration#inspect` shows `[FILTERED]` in place of the API key.
- A Warmup API key with surrounding whitespace or control characters is rejected, because the transport would otherwise quote it unredacted in its own error; a Warmup base URL must be `https://`; and the Warmup SMTP test masks the username and password out of every error it raises.

## [2.1.8] - 2026-08-14

### Fixed

- `Gemfile.lock` matches the gemspec version, so a frozen install can resolve the gem.

## [2.1.7] - 2026-06-17

### Changed

- First published release with the 2.1.6 `validate_batch` fix (2.1.6 was tagged but not published); `Gemfile.lock` bumped to the new version.

## [2.1.6] - 2026-06-17 (tagged, never published to RubyGems; shipped in 2.1.7)

### Fixed

- `validate_batch` posts to `api.zerobounce.net` instead of `bulkapi.zerobounce.net`.

## [2.1.5] - 2026-06-10

### Added

- `catchall_domain` on validation results.

## [2.1.4] - 2026-04-18

### Changed

- Development stack: tests run on Ruby 3.5+/4, VCR 6.4; `yard` raised for a Dependabot security advisory (the tagged, unpublished 2.1.2 and 2.1.3 hold the same line of work).

## [2.1.1] - 2026-04-09

### Security

- Development and transitive dependency floors were raised for REXML, Addressable, and YARD.

## [2.1.0] - 2026-04-08

### Added

- Optional bulk get-file parameters, including download type and activity data.

## [2.0.13] - 2026-03-03

### Changed

- Version bump only (publish workflow checks; no library change from 2.0.12).

## [2.0.12] - 2026-03-03 (tagged, never published to RubyGems)

### Changed

- License the project under MIT.

## [2.0.1] - 2026-03-03 (tagged, never published to RubyGems)

### Security

- Uploaded file paths must stay under the current directory.

## [2.0.0] - 2026-03-03 (tagged, never published to RubyGems)

### Changed

- Release the 2.0 line of the gem.

## [1.2.0] - 2025-10-22

### Changed

- Live tests fixed; version bump (the same day's 1.3.0 tag adds `find_email` and `find_domain`).

## [1.1.2] - 2025-08-28

### Changed

- Version bump only.

## [1.1.1] - 2024-02-06

### Changed

- Version bump only.

## [1.1.0] - 2023-09-04

### Added

- `guessformat` (email finder) and its live tests.

## [1.0.1] - 2023-05-13

### Added

- Activity data on `validate`.

## [1.0.0] - 2023-05-05

### Changed

- Gem renamed `zerobounce-sdk`; VCR-backed mock specs.

## [0.4.0] - 2023-05-05

### Changed

- Published to RubyGems; no matching commit in this repository (the next published version, 1.0.0, is the same day).

## [1.3.0] - 2025-10-22 (tagged, never published to RubyGems)

### Added

- `find_email` and `find_domain`.

### Deprecated

- `guessformat`. Use `find_email` or `find_domain`.

## [0.3.0] - 2023-09-18 (never published to RubyGems)

### Changed

- Ruby and Bundler version requirements.

## [0.2.0] - 2023-09-12 (never published to RubyGems)

### Changed

- Faraday requirements, and the minimum Ruby version is 2.5.

## [0.1.2] - 2023-04-18 (never published to RubyGems)

### Fixed

- Error-body detection no longer depends on a quote immediately after the colon.

## [0.1.1] - 2023-04-12 (never published to RubyGems)

### Fixed

- Removed safe-navigation calls so the client runs on older Ruby.

## [0.1.0] - 2023-04-07 (never published to RubyGems)

### Added

- Initial client for ZeroBounce API v2.

[3.2.0]: https://github.com/zerobounce/zero-bounce-ruby/compare/v3.1.0...v3.2.0
[3.1.0]: https://github.com/zerobounce/zero-bounce-ruby/compare/v3.0.0...v3.1.0
[3.0.1]: https://github.com/zerobounce/zero-bounce-ruby/compare/v3.0.0...v3.0.1
[3.0.0]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.2.0...v3.0.0
[2.2.0]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.8...v2.2.0
[2.1.8]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.7...v2.1.8
[2.1.7]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.6...v2.1.7
[2.1.6]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.5...v2.1.6
[2.1.5]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.4...v2.1.5
[2.1.4]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.1...v2.1.4
[2.1.1]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.1.0...v2.1.1
[2.1.0]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.0.13...v2.1.0
[2.0.13]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.0.12...v2.0.13
[2.0.12]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.0.1...v2.0.12
[2.0.1]: https://github.com/zerobounce/zero-bounce-ruby/compare/v2.0.0...v2.0.1
[2.0.0]: https://github.com/zerobounce/zero-bounce-ruby/compare/v1.3.0...v2.0.0
[1.3.0]: https://github.com/zerobounce/zero-bounce-ruby/releases/tag/v1.3.0
[1.2.0]: https://github.com/zerobounce/zero-bounce-ruby/commit/28fcc43
[1.1.2]: https://github.com/zerobounce/zero-bounce-ruby/releases/tag/v1.1.2
[1.1.1]: https://github.com/zerobounce/zero-bounce-ruby/commit/ee18dc5
[1.1.0]: https://github.com/zerobounce/zero-bounce-ruby/commit/26b463f
[1.0.1]: https://github.com/zerobounce/zero-bounce-ruby/commit/0d1b29e
[1.0.0]: https://github.com/zerobounce/zero-bounce-ruby/commit/5ed7d51
[0.4.0]: https://rubygems.org/gems/zerobounce-sdk/versions/0.4.0
[0.3.0]: https://github.com/zerobounce/zero-bounce-ruby/commit/86ccabe
[0.2.0]: https://github.com/zerobounce/zero-bounce-ruby/commits/f143791
[0.1.2]: https://github.com/zerobounce/zero-bounce-ruby/commits/f143791
[0.1.1]: https://github.com/zerobounce/zero-bounce-ruby/commits/f143791
[0.1.0]: https://github.com/zerobounce/zero-bounce-ruby/commits/f143791
