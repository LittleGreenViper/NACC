#!/usr/bin/env python3
"""Validate NACC's translated resources, optionally including built app bundles."""

import argparse
from collections import Counter
import json
from pathlib import Path
import plistlib
import re
import subprocess
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / 'Sources/Shared/Resources'
LANGUAGES = ('de', 'el', 'es', 'es-419', 'fr', 'it', 'pt-BR')
INVARIANTS = {'SLUG-INITIAL-TITLE', 'SLUG-URL-STRING', 'SLUG-COPYRIGHT-BUTTON', 'SLUG-WIDGET-NAME'}
REPORT_KEYS = {
    'SLUG-STATEMENT-IN-RECOVERY-SINCE', 'SLUG-STATEMENT-CLEANDATE-SEPARATOR',
    'SLUG-STATEMENT-NO-CLEANTIME', 'SLUG-CLEANTIME-DIVIDER',
    'SLUG-PREFIX-CLEANTIME-YEAR-EXACT', 'SLUG-PREFIX-CLEANTIME-YEARS-EXACT',
    'SLUG-PREFIX-CLEANTIME-YEAR', 'SLUG-PREFIX-CLEANTIME-YEARS',
    'SLUG-PREFIX-CLEANTIME-MONTH', 'SLUG-PREFIX-CLEANTIME-MONTHS',
    'SLUG-PREFIX-CLEANTIME-DAY', 'SLUG-PREFIX-CLEANTIME-DAYS',
    'SLUG-JOINING-CHAR', 'SLUG-ENDING-CHAR',
}
ENTRY = re.compile(r'^\s*"((?:\\.|[^"\\])*)"\s*=\s*"((?:\\.|[^"\\])*)"\s*;', re.M)
ARGUMENT = re.compile(r'%(?:\d+\$)?[-+#0 ]*(?:\d+|\*)?(?:\.(?:\d+|\*))?(?:hh|ll|[hlLzjtq])?([@diouxXfFeEgGcCsSpaA])|\$\{([^}]+)\}')
errors = []
checked = 0


def check(condition, message):
    if not condition:
        errors.append(message)


def arguments(value):
    return Counter(ARGUMENT.findall(value.replace('%%', '')))


def read_strings(path):
    global checked
    checked += 1
    # plutil validates both source text and compiled binary .strings resources.
    result = subprocess.run(['plutil', '-convert', 'json', '-o', '-', str(path)], capture_output=True, text=True)
    if result.returncode:
        errors.append(f'{path}: {result.stderr or result.stdout}')
        return {}
    result = json.loads(result.stdout)
    data = path.read_bytes()
    if data.startswith(b'bplist'):
        return result
    # Xcode can also compile .strings as UTF-16 text with a byte order mark.
    encoding = 'utf-16' if data.startswith((b'\xff\xfe', b'\xfe\xff')) else 'utf-8-sig'
    keys = [json.loads('"' + match[0] + '"') for match in ENTRY.findall(data.decode(encoding))]
    duplicates = [key for key, count in Counter(keys).items() if count > 1]
    check(not duplicates, f'{path}: duplicate keys: {duplicates}')
    return result


def compare(reference, translated, path):
    check(reference.keys() <= translated.keys(), f'{path}: missing keys: {reference.keys() - translated.keys()}')
    for key in reference.keys() & translated.keys():
        check(bool(translated[key]), f'{path}: empty value for {key}')
        check(arguments(reference[key]) == arguments(translated[key]), f'{path}: mismatched format arguments for {key}')


# ##################################################################
def check_shared_copy(language, strings, watch, intent, settings):
    """Check wording that must stay the same across the app and its extensions.

    Args:
        language: Identifier used to report a disagreement.
        strings: Localizable.strings for the language being checked.
        watch: WatchStrings catalog entries for that language.
        intent: Localized Siri intent strings keyed by their definition IDs.
        settings: Titles and values used by the Settings bundle.
    """
    for key, other, source in [
        ('SLUG-CLEANDATE-PICKER-TITLE', watch, 'SLUG-SELECT-DATE'),
        ('SLUG-INTENTS-SHORTTITLE', watch, 'SLUG-WIDGET-SHORT-DESC'),
        ('SLUG-WIDGET-SUBTITLE', watch, 'SLUG-WIDGET-SUBTITLE'),
        ('SLUG-WIDGET-DESCRIPTION', watch, 'SLUG-WIDGET-SUBTITLE'),
        ('SLUG-WIDGET-ENTRY-PROMPT', watch, 'SLUG-WIDGET-ENTRY-PROMPT'),
        ('SLUG-WIDGET-ENTRY-INVALID', watch, 'SLUG-WIDGET-ENTRY-INVALID'),
        ('Enter Your Clean Date', watch, 'SLUG-WIDGET-ENTRY-PROMPT'),
        ('You must enter a valid clean date!', watch, 'SLUG-WIDGET-ENTRY-INVALID'),
        ('SLUG-ACC-DATEPICKER-LABEL', intent, 'WQ0Lno'),
        ('SLUG-DISPLAY-CLEANTIME-ACTIVITY-TITLE', intent, 'oaSRoe'),
        ('SLUG-COPYRIGHT-BUTTON', settings, 'SLUG-COPYRIGHT'),
    ]:
        check(key in strings and strings[key] == other.get(source), f'{language}: {key} disagrees with {source}')
    check(intent.get('trmFCl') == intent.get('PSX6yz'), f'{language}: inconsistent Siri summaries')
    # English report fragments come from LGV_UICleantime.
    if language != 'en':
        for unit in ('DAY', 'DAYS'):
            check(strings.get(f'SLUG-COMPLICATION-CLEANTIME-{unit}') == strings.get(f'SLUG-PREFIX-CLEANTIME-{unit}'),
                  f'{language}: inconsistent report and complication wording for {unit}')


# ##################################################################
def main(bundles):
    """Validate every source locale and compare supplied builds against their source tables.

    Args:
        bundles: Paths to built app or extension resource folders.

    Returns:
        Zero on success, or one if a localization check failed.
    """
    base = read_strings(RESOURCES / 'Base.lproj/Localizable.strings')
    info = read_strings(RESOURCES / 'Base.lproj/InfoPlist.strings')
    shortcuts = read_strings(RESOURCES / 'en.lproj/AppShortcuts.strings')
    settings = read_strings(RESOURCES / 'Settings.bundle/en.lproj/Settings.strings')
    intent = read_strings(ROOT / 'Sources/NACCIntents/en.lproj/NACCIntents.strings')
    translations = {'Base': base}
    permissions = {'Base': info}
    settings_tables = {'en': settings}
    intent_tables = {'en': intent}
    for language in LANGUAGES:
        path = RESOURCES / f'{language}.lproj/Localizable.strings'
        values = read_strings(path)
        translations[language] = values
        compare(base, values, path)
        check(set(values) == set(base) | REPORT_KEYS, f'{path}: inconsistent interface/report key set')
        for key in INVARIANTS:
            check(values.get(key) == base[key], f'{path}: changed URL, copyright, or app identity in {key}')
        for key in REPORT_KEYS:
            value = values.get(key, '')
            if key.endswith(('YEARS-EXACT', 'YEARS', 'MONTHS', 'DAYS')):
                check(arguments(value) == Counter({('d', ''): 1}), f'{path}: invalid numeric report format in {key}')
        for key in ('SLUG-STATEMENT-IN-RECOVERY-SINCE', 'SLUG-STATEMENT-CLEANDATE-SEPARATOR', 'SLUG-CLEANTIME-DIVIDER', 'SLUG-JOINING-CHAR'):
            check(values.get(key, '').endswith(' '), f'{path}: missing joining space for report fragment {key}')
        for key in ('SLUG-STATEMENT-CLEANDATE-SEPARATOR', 'SLUG-CLEANTIME-DIVIDER'):
            check(values.get(key, '').startswith('\n'), f'{path}: missing report newline in {key}')
        check(sum(values.get(key) != value for key, value in base.items()) > len(base) // 2, f'{path}: appears to contain English placeholder translations')
        for path, reference, tables in [
            (RESOURCES / f'{language}.lproj/InfoPlist.strings', info, permissions),
            (RESOURCES / f'{language}.lproj/AppShortcuts.strings', shortcuts, None),
            (RESOURCES / f'Settings.bundle/{language}.lproj/Settings.strings', settings, settings_tables),
            (ROOT / f'Sources/NACCIntents/{language}.lproj/NACCIntents.strings', intent, intent_tables),
        ]:
            translated = read_strings(path)
            compare(reference, translated, path)
            check(set(translated) == set(reference), f'{path}: inconsistent key set')
            if tables is not None:
                tables[language] = translated

    catalogs = {}
    for name in ('WatchStrings', 'WidgetStrings'):
        path = RESOURCES / f'{name}.xcstrings'
        catalog = json.loads(path.read_text())
        catalogs[name] = catalog['strings']
        check(catalog['sourceLanguage'] == 'en', f'{path}: unexpected source language')
        for key, item in catalog['strings'].items():
            locales = item['localizations']
            check(set(locales) == {'en', *LANGUAGES}, f'{path}: incomplete language coverage for {key}')
            source = locales['en']['stringUnit']['value']
            for language, translation in locales.items():
                unit = translation['stringUnit']
                check(unit['state'] == 'translated' and bool(unit['value']), f'{path}: unfinished translation for {language}/{key}')
                check(arguments(source) == arguments(unit['value']), f'{path}: mismatched arguments for {language}/{key}')

    for language in ('en', *LANGUAGES):
        watch = {key: item['localizations'].get(language, {}).get('stringUnit', {}).get('value')
                 for key, item in catalogs['WatchStrings'].items()}
        check_shared_copy(language, translations['Base' if language == 'en' else language], watch,
                          intent_tables[language], settings_tables[language])

    # A key found only in a named catalog cannot resolve through localizedVariant.
    for path in (ROOT / 'Sources').rglob('*.swift'):
        swift = path.read_text()
        for key in re.findall(r'"(SLU[GR]-[^"\n]+)"\s*\.localizedVariant', swift):
            check(key in base, f'{path}: missing Localizable.strings key: {key}')
        for key, table in re.findall(r'(?:NSLocalizedString|LocalizedStringResource)\(\s*"([^"]+)",\s*table(?:Name)?:\s*"([^"]+)"', swift):
            check(key in catalogs.get(table, {}), f'{path}: missing {table} key: {key}')

    # Ensure the Siri translations use actual IDs from the intent definition.
    definition = ROOT / 'Sources/NACCIntents/Base.lproj/NACCIntents.intentdefinition'
    tree = ET.parse(definition)
    ids = set()
    for dictionary in tree.iter('dict'):
        pairs = list(dictionary)
        fields = {key.text: value.text for key, value in zip(pairs[::2], pairs[1::2])}
        for key, identifier in fields.items():
            if key.endswith('ID'):
                ids.add(identifier)
                if identifier in intent:
                    check(fields.get(key[:-2]) == intent[identifier], f'{definition}: stale English text for {identifier}')
    check(set(intent) <= ids, f'{definition}: translation IDs do not match the intent definition: {set(intent) - ids}')

    for bundle in bundles:
        resources = [('Localizable', translations, bundle)]
        if (bundle / 'Settings.bundle').exists():
            resources.append(('Settings', settings_tables, bundle / 'Settings.bundle'))
            resources.append(('InfoPlist', permissions, bundle))
            plist = bundle.parent / 'Info.plist' if bundle.name == 'Resources' else bundle / 'Info.plist'
            defaults = plistlib.loads(plist.read_bytes()) if plist.exists() else {}
            for key in ('NSCalendarsUsageDescription', 'NSCalendarsWriteOnlyAccessUsageDescription',
                        'NSContactsUsageDescription', 'NSPhotoLibraryAddUsageDescription'):
                check(defaults.get(key) == info.get(key), f'{plist}: missing or stale fallback for {key}')
        if (bundle / 'Base.lproj/NACCIntents.intentdefinition').exists():
            resources.append(('NACCIntents', intent_tables, bundle))
        for name, tables, folder in resources:
            for language, expected in tables.items():
                path = folder / f'{language}.lproj/{name}.strings'
                check(path.exists(), f'{path}: missing compiled translation')
                if path.exists():
                    check(read_strings(path) == expected, f'{path}: compiled translation differs from source')
        for name, catalog in catalogs.items():
            if not (bundle / f'en.lproj/{name}.strings').exists():
                continue
            for language in ('en', *LANGUAGES):
                path = bundle / f'{language}.lproj/{name}.strings'
                check(path.exists(), f'{bundle}: missing compiled {language}/{name}')
                if path.exists():
                    expected = {key: item['localizations'][language]['stringUnit']['value'] for key, item in catalog.items()}
                    actual = read_strings(path)
                    check(actual == expected, f'{path}: compiled catalog differs from source')

    if errors:
        print('\n'.join(errors), file=sys.stderr)
        return 1
    print(f'Passed: {checked} strings files, {len(LANGUAGES)} translated locales, 2 catalogs, all format arguments and report fragments, and {len(bundles)} built bundles.')
    return 0


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bundle', type=Path, action='append', default=[], help='Built app/extension bundle; may be repeated.')
    sys.exit(main(parser.parse_args().bundle))
