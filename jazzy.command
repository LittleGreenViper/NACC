#!/bin/sh
set -eu

cd "$(dirname "$0")"

stage=$(mktemp -d "${TMPDIR:-/tmp}/nacc-jazzy.XXXXXX")
trap 'rm -rf "$stage"' EXIT

repo_url=https://github.com/LittleGreenViper/NACC
pages_url=https://littlegreenviper.github.io/NACC
version=$(xcodebuild -project NACC.xcodeproj -target "Main App Target" -configuration Release -showBuildSettings |
    awk '$1 == "MARKETING_VERSION" { print $3 }')
test -n "$version"

# Repository files are outside the GitHub Pages publishing directory.
sed -e "s|](CHANGELOG.md)|]($repo_url/blob/master/CHANGELOG.md)|g" \
    -e "s|](NACC.xcworkspace)|]($repo_url/tree/master/NACC.xcworkspace)|g" \
    -e "s|](Tests/README.md)|]($repo_url/blob/master/Tests/README.md)|g" \
    -e "s|](LICENSE)|]($repo_url/blob/master/LICENSE)|g" \
    README.md > "$stage/README.md"

generate_docs() {
    section=$1
    title=$2
    scheme=$3
    module=$4
    sources=$5
    readme=$6
    output="$stage/$section"

    if [ "$section" != mainapp ]; then
        sed "s|](../index.html)|]($pages_url/)|g" "$readme" > "$stage/$section.md"
        readme="$stage/$section.md"
    fi

    printf '\nCreating docs for %s\n' "$title"
    jazzy --readme "$readme" \
          --module "$module" \
          --module-version "$version" \
          --build-tool-arguments "-workspace,NACC.xcworkspace,-scheme,$scheme,-configuration,Debug,-destination,generic/platform=iOS Simulator,-derivedDataPath,$stage/$section-build,-clonedSourcePackagesDirPath,$stage/packages,CODE_SIGNING_ALLOWED=NO" \
          --include 'Sources/*' \
          --github-url "$repo_url/tree/master/$sources" \
          --github-file-prefix "$repo_url/blob/master" \
          --root-url "$pages_url/$section/" \
          --docset-icon icon.png \
          --title "$title" \
          --min-acl private \
          --output "$output" \
          --theme fullwidth
    test -s "$output/index.html"
    test -s "$output/search.json"

    docset="$output/docsets/$module.docset"
    documents="$docset/Contents/Resources/Documents"
    cp icon.png "$output/"
    cp icon.png "$documents/"
    if [ "$section" = mainapp ]; then
        cp img/* "$output/img/"
        cp img/* "$documents/img/"
    fi
    tar -czf "$output/docsets/$module.tgz" -C "$output/docsets" "$module.docset"
}

generate_docs mainapp "NACC App Documentation" "Main App Target" NACC Sources/NACC "$stage/README.md"
generate_docs widget "NACC Widget Documentation" "Widget Target" Widget_Target Sources/NACCWidget Sources/NACCWidget/README.md
generate_docs intent "NACC Intents Documentation" "Intents Target" Intents_Target Sources/NACCIntents Sources/NACCIntents/README.md
# The iPhone scheme builds the embedded Watch app and complication together.
generate_docs watch "NACC Watch App Documentation" "Main App Target" Watch_Target Sources/NACCWatch Sources/NACCWatch/README.md
generate_docs complication "NACC Watch Complication Documentation" "Main App Target" Complications_Target Sources/NACCWatchComplication Sources/NACCWatchComplication/README.md

# Replace the generated sections only after every target has built successfully.
for section in mainapp widget intent watch complication; do
    mkdir -p "docs/$section"
    rsync -a --delete --exclude=.DS_Store "$stage/$section/" "docs/$section/"
done
cp icon.png docs/
