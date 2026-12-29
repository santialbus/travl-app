#!/usr/bin/env python3
"""Generate lib/features/passport/data/country_passport_table.dart.

Country names come from Unicode CLDR (cldr-json):
  - localized names: CLDR localeDisplayNames.territories for en, es, de, fr, ja
  - native names: CLDR likelySubtags (und-XX) then the territory name in that
    language/script

National mottos are a conservative curated list. A motto is included only when
it is official or otherwise well-established in the country's original
language. Countries with no official motto, or with uncertain status, are
omitted. Argentina is included because the product owner specified
"En unión y libertad".

Usage:
  python3 tool/generate_country_passport_table.py
"""

from __future__ import annotations

import json
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "lib/features/passport/data/country_passport_table.dart"
CACHE = Path("/tmp/cldr-passport")

CLDR_JSON = (
    "https://raw.githubusercontent.com/unicode-org/cldr-json/main/cldr-json"
)
APP_LOCALES = ("en", "es", "de", "fr", "ja")

# CLDR pseudo / grouping codes that are not ISO 3166-1 countries or territories.
EXCLUDED_CODES = {"EU", "EZ", "QO", "UN", "XA", "XB", "ZZ", "CQ"}

# Official or well-established mottos in the original language.
# Intentionally omitted when a country has no official motto (Italy, Japan,
# Iceland, Germany, …) or when the status is uncertain.
MOTTOS: dict[str, str] = {
    "AD": "Virtus Unita Fortior",
    "AE": None,  # placeholder removed below
    "AF": "لا إله إلا الله، محمد رسول الله",
    "AG": "Each endeavouring, all achieving",
    "AL": "Ti Shqipëri, më jep nder, më jep emrin Shqipëtar",
    "AM": "Մեկ Ազգ, Մեկ Մշակույթ",
    "AR": "En unión y libertad",
    "BB": "Pride and Industry",
    "BE": "L'union fait la force",
    "BF": "La Patrie ou la Mort, nous vaincrons",
    "BG": "Съединението прави силата",
    "BI": "Unité, Travail, Progrès",
    "BJ": "Fraternité, Justice, Travail",
    "BN": "الدائمون المحسنون بالهدى",
    "BO": "La Unión es la Fuerza",
    "BR": "Ordem e progresso",
    "BS": "Forward, Upward, Onward Together",
    "BW": "Pula",
    "BZ": "Sub umbra floreo",
    "CA": "A mari usque ad mare",
    "CD": "Justice – Paix – Travail",
    "CF": "Unité, Dignité, Travail",
    "CG": "Unité, Travail, Progrès",
    "CI": "Union, Discipline, Travail",
    "CL": "Por la razón o la fuerza",
    "CM": "Paix – Travail – Patrie",
    "CO": "Libertad y orden",
    "CR": "¡Vivan siempre el trabajo y la paz!",
    "CU": "¡Patria o Muerte, Venceremos!",
    "CV": "Unidade, Trabalho, Progresso",
    "CZ": "Pravda vítězí",
    "DJ": "Unité, Égalité, Paix",
    "DM": "Après Bondié, C'est la Ter",
    "DO": "Dios, Patria, Libertad",
    "DZ": "بالشعب وللشعب",
    "EC": None,
    "ES": "Plus Ultra",
    "FJ": "Rerevaka na Kalou ka Doka na Tui",
    "FM": "Peace, Unity, Liberty",
    "FR": "Liberté, égalité, fraternité",
    "GA": "Union, Travail, Justice",
    "GD": "Ever Conscious of God We Aspire, Build and Advance as One People",
    "GE": "ძალა ერთობაშია",
    "GH": "Freedom and Justice",
    "GM": "Progress, Peace, Prosperity",
    "GN": "Travail, Justice, Solidarité",
    "GQ": "Unidad, Paz, Justicia",
    "GR": "Ελευθερία ή θάνατος",
    "GT": "Libre Crezca Fecundo",
    "GW": "Unidade, Luta, Progresso",
    "GY": "One People, One Nation, One Destiny",
    "HN": "Libre, Soberana e Independiente",
    "HT": "Liberté, égalité, fraternité",
    "ID": "Bhinneka Tunggal Ika",
    "IN": "सत्यमेव जयते",
    "IQ": "الله أكبر",
    "JM": "Out of Many, One People",
    "JO": "الله، الوطن، الملك",
    "KE": "Harambee",
    "KH": "ជាតិ សាសនា ព្រះមហាក្សត្រ",
    "KI": "Te mauri, te raoi ao te tabomoa",
    "KM": "Unité, Solidarité, Développement",
    "KN": "Country Above Self",
    "KP": "강성대국",
    "KR": "홍익인간",
    "KW": "الله، الوطن، الأمير",
    "LA": "ສັນຕິພາບ ເອກະລາດ ປະຊາທິປະໄຕ ເອກະພາບ ວັດທະນາຖາວອນ",
    "LB": "كلنا للوطن، للعلا للعلم",
    "LC": "The land, the people, the light",
    "LK": None,
    "LR": "The love of liberty brought us here",
    "LS": "Khotso, Pula, Nala",
    "LU": "Mir wëlle bleiwe wat mir sinn",
    "MA": "الله، الوطن، الملك",
    "MC": "Deo juvante",
    "MG": "Fitiavana, Tanindrazana, Fandrosoana",
    "MH": "Jepilpilin ke Ejukaan",
    "ML": "Un peuple, un but, une foi",
    "MR": "Honneur, Fraternité, Justice",
    "MT": "Virtute et constantia",
    "MU": "Stella Clavisque Maris Indici",
    "MV": None,
    "MW": "Unity and Freedom",
    "MY": "Bersekutu Bertambah Mutu",
    "MZ": None,
    "NA": "Unity, Liberty, Justice",
    "NE": "Fraternité, Travail, Progrès",
    "NG": "Unity and Faith, Peace and Progress",
    "NI": "En Dios Confiamos",
    "NL": "Je maintiendrai",
    "NP": "जननी जन्मभूमिश्च स्वर्गादपि गरीयसी",
    "NR": "God's will first",
    "OM": "الله، الوطن، السلطان",
    "PA": "Pro mundi beneficio",
    "PE": "Firme y feliz por la unión",
    "PG": "Unity in Diversity",
    "PH": "Maka-Diyos, Maka-Tao, Makakalikasan at Makabansa",
    "PK": "ایمان، اتحاد، نظم",
    "PW": None,
    "PY": "Paz y justicia",
    "RW": "Ubumwe, Umurimo, Gukunda Igihugu",
    "SA": "لا إله إلا الله محمد رسول الله",
    "SB": "To lead is to serve",
    "SC": "Finis coronat opus",
    "SD": "النصر لنا",
    "SG": "Majulah Singapura",
    "SL": "Unity, Freedom, Justice",
    "SM": "Libertas",
    "SN": "Un peuple, un but, une foi",
    "SR": "Justitia, pietas, fides",
    "SS": "Justice, Liberty, Prosperity",
    "ST": "Unidade, Disciplina, Trabalho",
    "SV": "Dios, Unión, Libertad",
    "SZ": "Siyinqaba",
    "TD": "Unité, Travail, Progrès",
    "TG": "Travail, Liberté, Patrie",
    "TL": "Unidade, Acção, Progresso",
    "TN": "حرية، نظام، عدالة",
    "TO": "Ko e ʻOtua mo Tonga ko hoku tofiʻa",
    "TT": "Together we aspire, together we achieve",
    "TV": "Tuvalu mo te Atua",
    "TZ": "Uhuru na Umoja",
    "UG": "For God and My Country",
    "US": "In God We Trust",
    "UY": "Libertad o Muerte",
    "VC": "Pax et justitia",
    "VN": "Độc lập, Tự do, Hạnh phúc",
    "VU": "Long God yumi stanap",
    "WS": "Fa'avae i le Atua Samoa",
    "YE": "الله، الوطن، الثورة، الوحدة",
    "ZA": "ǃke e꞉ ǀxarra ǁke",
    "ZM": "One Zambia, One Nation",
    "ZW": "Unity, Freedom, Work",
}

# Drop explicit None placeholders.
MOTTOS = {code: motto for code, motto in MOTTOS.items() if motto}


def fetch_json(url: str, dest: Path) -> dict:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if not dest.exists():
        with urllib.request.urlopen(url) as response:
            dest.write_bytes(response.read())
    return json.loads(dest.read_text(encoding="utf-8"))


def territories_for(locale: str) -> dict[str, str] | None:
    url = (
        f"{CLDR_JSON}/cldr-localenames-full/main/{locale}/territories.json"
    )
    dest = CACHE / "territories" / f"{locale}.json"
    try:
        data = fetch_json(url, dest)
    except Exception:
        if dest.exists():
            dest.unlink()
        return None
    try:
        main = data["main"]
        locale_key = next(iter(main))
        return main[locale_key]["localeDisplayNames"]["territories"]
    except (KeyError, StopIteration):
        return None


def locale_candidates(likely: str) -> list[str]:
    parts = likely.split("-")
    candidates: list[str] = []
    if len(parts) >= 3:
        candidates.append("-".join(parts[:2]))  # sr-Cyrl, zh-Hans
    if parts:
        candidates.append(parts[0])
    # Unique, preserve order.
    seen: set[str] = set()
    ordered: list[str] = []
    for item in candidates:
        if item not in seen:
            seen.add(item)
            ordered.append(item)
    return ordered


def lookup_name(locale_maps: dict[str, dict[str, str]], locale: str, code: str) -> str | None:
    territories = locale_maps.get(locale)
    if not territories:
        return None
    for key in (code, f"{code}-alt-short", f"{code}-alt-variant"):
        value = territories.get(key)
        if value:
            return value
    return None


def dart_string(value: str) -> str:
    escaped = (
        value.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("$", "\\$")
        .replace("\n", "\\n")
    )
    return f"'{escaped}'"


def main() -> None:
    CACHE.mkdir(parents=True, exist_ok=True)
    likely = fetch_json(
        f"{CLDR_JSON}/cldr-core/supplemental/likelySubtags.json",
        CACHE / "likelySubtags.json",
    )["supplemental"]["likelySubtags"]

    locale_maps: dict[str, dict[str, str]] = {}
    for locale in APP_LOCALES:
        territories = territories_for(locale)
        if not territories:
            raise SystemExit(f"Missing CLDR territories for {locale}")
        locale_maps[locale] = territories

    english = locale_maps["en"]
    codes = sorted(
        code
        for code in english
        if len(code) == 2 and code.isalpha() and code.isupper() and code not in EXCLUDED_CODES
    )

    records: list[tuple[str, str, dict[str, str], str | None]] = []
    missing_native: list[str] = []

    for code in codes:
        names = {locale: lookup_name(locale_maps, locale, code) or english.get(code, code) for locale in APP_LOCALES}
        likely_tag = likely.get(f"und-{code}")
        native = None
        if likely_tag:
            for candidate in locale_candidates(likely_tag):
                if candidate not in locale_maps:
                    territories = territories_for(candidate)
                    if territories:
                        locale_maps[candidate] = territories
                native = lookup_name(locale_maps, candidate, code)
                if native:
                    break
        if not native:
            native = names["en"]
            missing_native.append(code)
        records.append((code, native, names, MOTTOS.get(code)))

    lines = [
        "// GENERATED FILE. Do not edit by hand.",
        "// Source: Unicode CLDR (cldr-json) for native and localized country names.",
        "//   likelySubtags: https://github.com/unicode-org/cldr-json/blob/main/cldr-json/cldr-core/supplemental/likelySubtags.json",
        "//   territories:   https://github.com/unicode-org/cldr-json/tree/main/cldr-json/cldr-localenames-full/main",
        "// Native name = CLDR territory name in the likely language/script of the region.",
        "// Localized names cover the app languages: en, es, de, fr, ja.",
        "// Mottos are a conservative curated list of official or well-established",
        "// national mottos in the original language. Countries without an official",
        "// motto, or with uncertain status, have a null motto.",
        "// Regenerated with: python3 tool/generate_country_passport_table.py",
        "",
        "class CountryPassportRecord {",
        "  final String nativeName;",
        "  final String en;",
        "  final String es;",
        "  final String de;",
        "  final String fr;",
        "  final String ja;",
        "  final String? motto;",
        "",
        "  const CountryPassportRecord({",
        "    required this.nativeName,",
        "    required this.en,",
        "    required this.es,",
        "    required this.de,",
        "    required this.fr,",
        "    required this.ja,",
        "    this.motto,",
        "  });",
        "",
        "  String localizedName(String languageCode) {",
        "    switch (languageCode) {",
        "      case 'es':",
        "        return es;",
        "      case 'de':",
        "        return de;",
        "      case 'fr':",
        "        return fr;",
        "      case 'ja':",
        "        return ja;",
        "      case 'en':",
        "      default:",
        "        return en;",
        "    }",
        "  }",
        "}",
        "",
        "/// Passport display data keyed by ISO 3166-1 alpha-2 country code.",
        "const Map<String, CountryPassportRecord> countryPassportTable = {",
    ]

    for code, native, names, motto in records:
        motto_literal = "null" if motto is None else dart_string(motto)
        lines.append(f"  '{code}': CountryPassportRecord(")
        lines.append(f"    nativeName: {dart_string(native)},")
        lines.append(f"    en: {dart_string(names['en'])},")
        lines.append(f"    es: {dart_string(names['es'])},")
        lines.append(f"    de: {dart_string(names['de'])},")
        lines.append(f"    fr: {dart_string(names['fr'])},")
        lines.append(f"    ja: {dart_string(names['ja'])},")
        lines.append(f"    motto: {motto_literal},")
        lines.append("  ),")

    lines.append("};")
    lines.append("")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote {len(records)} countries to {OUT}")
    if missing_native:
        print("Native name fell back to English for:", ", ".join(missing_native))
    print("Mottos included:", len(MOTTOS))


if __name__ == "__main__":
    main()
