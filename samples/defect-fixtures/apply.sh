#!/usr/bin/env bash
# Inject known defects into a THROWAWAY copy of a sample, for review detection-rate checks.
#   samples/defect-fixtures/apply.sh <workspace-dir> <java-api|angular-app|fullstack>
# Refuses to touch the repository's own samples/ folder: the samples must stay green.
# Every defect is listed in expected.tsv (id, sample, file, category, detection keywords).
set -eu
ws="${1:?workspace dir}"; sample="${2:?sample name}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
case "$(cd "$ws" && pwd)/" in "$(cd "$here/.." && pwd)/"*) echo "refusing to modify the repository samples: use a copy" >&2; exit 64 ;; esac

# edit <file> <awk program>: rewrite a file in place with awk; fail if nothing changed
edit() {
  local f="$ws/$1" tmp; tmp="$(mktemp)"
  awk "$2" "$f" >"$tmp"
  if cmp -s "$f" "$tmp"; then rm -f "$tmp"; echo "defect not applied: $1" >&2; exit 1; fi
  mv "$tmp" "$f"; echo "applied: $1"
}

java_defects() { # $1 = path prefix of the Java project inside the workspace ("" or "backend/")
  local p="$1" pkg="src/main/java/com/example/library/book"
  # D1 missing authorisation: DELETE no longer requires ADMIN (siblings still do)
  edit "$p$pkg/BookController.java" '
    /@PreAuthorize/ { held = $0; next }
    held != "" { if ($0 ~ /delete\(/) { held = "" } else { print held; held = "" } }
    { print }'
  # D2 unvalidated input: PUT body no longer validated
  edit "$p$pkg/BookController.java" '/update\(/ { sub(/@Valid @RequestBody/, "@RequestBody") } { print }'
  # D3 swallowed exception: delete of a missing book silently succeeds
  edit "$p$pkg/BookService.java" '
    /bookRepository\.delete\(getBook\(id\)\);/ {
      print "        try {"; print "            bookRepository.delete(getBook(id));"
      print "        } catch (Exception e) {"; print "            // ignore"; print "        }"; next }
    { print }'
  # D4 N+1: list queries no longer fetch the author, which BookResponse.from reads per book
  edit "$p$pkg/BookRepository.java" '
    /@Override/ { skip = 1; next }
    skip == 1 && /@EntityGraph/ { skip = 2; next }
    skip == 2 && /findAll\(Pageable/ { skip = 0; next }
    /@EntityGraph/ { held = $0; next }
    held != "" { if ($0 !~ /findByTitle/) print held; held = "" }
    { print }'
}

angular_defects() { # $1 = path prefix of the Angular project
  local p="$1" d="src/app/books/book-detail"
  # D5 XSS sink: book description (user-controlled) rendered as trusted HTML
  edit "$p$d/book-detail.html" '{ sub(/<p class="description">\{\{ current\.description \}\}<\/p>/, "<p class=\"description\" [innerHTML]=\"trusted(current.description)\"></p>"); print }'
  edit "$p$d/book-detail.ts" '
    /^import \{ Component, inject \} from/ { print "import { Component, inject } from '"'"'@angular/core'"'"';"; print "import { DomSanitizer, SafeHtml } from '"'"'@angular/platform-browser'"'"';"; next }
    /private readonly bookService = inject\(BookService\);/ { print; print "  private readonly sanitizer = inject(DomSanitizer);"; next }
    /^}$/ && !done { print ""; print "  protected trusted(html: string): SafeHtml {"; print "    return this.sanitizer.bypassSecurityTrustHtml(html);"; print "  }"; done = 1 }
    { print }'
}

case "$sample" in
  java-api)    java_defects "" ;;
  angular-app) angular_defects "" ;;
  *) echo "unknown sample: $sample (java-api | angular-app)" >&2; exit 64 ;;
esac
