set -eu
out=$(mktemp -d)
swiftc -module-cache-path "$out/cache" Core/Academy.swift Core/Catalog.swift Core/Feed.swift Core/Elements.swift Core/Physics.swift Tests/main.swift -o "$out/check"
"$out/check"
swiftc -frontend -parse Core/*.swift App/*.swift Widget/*.swift
