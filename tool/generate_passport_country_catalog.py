#!/usr/bin/env python3
"""Generate lib/features/passport/data/passport_country_catalog.dart.

Country names come from Unicode CLDR (via the cldr-json distribution):
  https://github.com/unicode-org/cldr-json

Native names use the CLDR territory language with the highest official or
de-facto official population, then look up the territory in that language's
CLDR locale. Localized names are the CLDR territory names for en, es, de,
fr and ja.

National mottos are a conservative curated list. A motto is included only
when it is official or otherwise well established (constitution, flag, coat
of arms, or equivalent). Countries with no official motto, or with only
unofficial / royal / historical mottos, are left empty. Argentina is
included because the product owner asked for "En unión y libertad".

Re-run from the repo root:
  python3 tool/generate_passport_country_catalog.py
"""

from __future__ import annotations

import json
import os
import sys
import urllib.error
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CACHE = Path(os.environ.get("CLDR_CACHE", "/tmp/cldr-passport"))
OUT = ROOT / "lib/features/passport/data/passport_country_catalog.dart"

CLDR_JSON = (
    "https://raw.githubusercontent.com/unicode-org/cldr-json/main/cldr-json"
)
APP_LOCALES = ("en", "es", "de", "fr", "ja")

# Pseudo / grouping codes that are not travel destinations.
EXCLUDED_TERRITORIES = {
    "EU",
    "EZ",
    "QO",
    "UN",
    "XA",
    "XB",
    "ZZ",
}

# Official or well-established national mottos in the original language.
# Omit a country rather than guess.
MOTTOS: dict[str, str] = {
    "AD": "Virtus Unita Fortior",
    "AF": "لا إله إلا الله، محمد رسول الله",
    "AG": "Each endeavouring, all achieving",
    "AL": "Ti Shqipëri, më jep nder, më jep emrin Shqipëtar",
    "AR": "En unión y libertad",
    "BB": "Pride and Industry",
    "BD": "Joy Bangla",  # skipped below if we decide it is no longer official
    "BE": "L'union fait la force",
    "BF": "La Patrie ou la Mort, nous vaincrons",
    "BG": "Съединението прави силата",
    "BH": "None",
    "BI": "Unité, Travail, Progrès",
    "BJ": "Fraternité, Justice, Travail",
    "BN": "الدائمون المحسنون بالهدى",
    "BO": "La Unión es la Fuerza",
    "BR": "Ordem e progresso",
    "BS": "Forward, Upward, Onward Together",
    "BT": "None",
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
    "CU": "¡Patria o Muerte, Venceremos!",
    "CV": "Unidade, Trabalho, Progresso",
    "CZ": "Pravda vítězí",
    "DJ": "Unité, Égalité, Paix",
    "DM": "Après Bondié, C'est la Ter",
    "DO": "Dios, Patria, Libertad",
    "DZ": "بالشعب و للشعب",
    "EC": "Dios, patria y libertad",
    "EE": "None",
    "EG": "None",
    "ER": "Victory to the Masses",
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
    "IR": "الله اکبر",
    "JM": "Out of Many, One People",
    "JO": "الله، الوطن، الملك",
    "KE": "Harambee",
    "KH": "ជាតិ សាសនា ព្រះមហាក្សត្រ",
    "KI": "Te mauri, te raoi ao te tabomoa",
    "KM": "Unité, Solidarité, Développement",
    "KN": "Country Above Self",
    "KR": "홍익인간",
    "KW": "الله، الوطن، الأمير",
    "LA": "ສັນຕິພາບ ເອກະລາດ ປະຊາທິປະໄຕ ເອກະພາບ ວັດທະນາຖາວອນ",
    "LB": "كلنا للوطن، للعلا للعلم",
    "LC": "The land, the people, the light",
    "LK": "None",
    "LR": "The love of liberty brought us here",
    "LS": "Khotso, Pula, Nala",
    "LU": "Mir wëlle bleiwe wat mir sinn",
    "MA": "الله، الوطن، الملك",
    "MC": "Deo juvante",
    "MG": "Fitiavana, Tanindrazana, Fandrosoana",
    "MH": "Jepilpilin ke Ejukaan",
    "ML": "Un peuple, un but, une foi",
    "MR": "شرف، إخاء، عدالة",
    "MT": "Virtute et constantia",
    "MU": "Stella Clavisque Maris Indici",
    "MV": "الدولة المحلديبية",
    "MW": "Unity and Freedom",
    "MY": "Bersekutu Bertambah Mutu",
    "MZ": "None",
    "NA": "Unity, liberty, justice",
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
    "PW": "None",
    "PY": "Paz y justicia",
    "RW": "Ubumwe, Umurimo, Gukunda Igihugu",
    "SA": "لا إله إلا الله محمد رسول الله",
    "SB": "To lead is to serve",
    "SC": "Finis coronat opus",
    "SD": "النصر لنا",
    "SG": "Majulah Singapura",
    "SL": "Unity, freedom, justice",
    "SM": "Libertas",
    "SN": "Un peuple, un but, une foi",
    "SO": "None",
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
    "VA": "None",
    "VC": "Pax et justitia",
    "VE": "None",
    "VN": "Độc lập, Tự do, Hạnh phúc",
    "VU": "Long God yumi stanap",
    "WS": "Fa'avae i le Atua Samoa",
    "ZA": "ǃke e꞉ ǀxarra ǁke",
    "ZM": "One Zambia, One Nation",
    "ZW": "Unity, Freedom, Work",
}

# Drop entries that are unofficial, disputed, citation-only, or no longer used.
for _code in (
    "AL",  # not clearly an official national motto
    "BD",  # Joy Bangla withdrawn as national slogan
    "BF",  # citation needed on Wikipedia
    "BH",
    "BT",
    "EC",  # citation needed
    "EE",
    "EG",
    "LK",
    "MV",  # citation needed
    "MZ",
    "PW",
    "SO",
    "VA",
    "VE",
):
    MOTTOS.pop(_code, None)

MOTTOS = {code: motto for code, motto in MOTTOS.items() if motto != "None"}


def fetch_json(url: str, dest: Path) -> dict | None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists():
        with dest.open(encoding="utf-8") as handle:
            return json.load(handle)
    try:
        with urllib.request.urlopen(url, timeout=60) as response:
            payload = response.read()
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return None
        raise
    dest.write_bytes(payload)
    return json.loads(payload.decode("utf-8"))


def load_territories(locale: str) -> dict[str, str] | None:
    folder = locale.replace("_", "-")
    data = fetch_json(
        f"{CLDR_JSON}/cldr-localenames-full/main/{folder}/territories.json",
        CACHE / f"territories-{folder}.json",
    )
    if data is None:
        return None
    main = data.get("main", {})
    if not main:
        return None
    locale_data = next(iter(main.values()))
    territories = (
        locale_data.get("localeDisplayNames", {}).get("territories", {})
    )
    return {
        code: name
        for code, name in territories.items()
        if "-" not in code and code.isalpha() and len(code) == 2
    }


def locale_candidates(language: str, territory: str, likely: dict[str, str]) -> list[str]:
    language = language.replace("_", "-")
    candidates: list[str] = []

    def add(value: str | None) -> None:
        if value and value not in candidates:
            candidates.append(value)

    add(language)
    parts = language.split("-")
    base = parts[0]
    script = parts[1] if len(parts) > 1 and len(parts[1]) == 4 else None

    likely_territory = likely.get(f"und-{territory}")
    if likely_territory:
        likely_parts = likely_territory.split("-")
        if likely_parts[0] == base:
            if len(likely_parts) >= 2 and len(likely_parts[1]) == 4:
                add(f"{likely_parts[0]}-{likely_parts[1]}")
            add(likely_parts[0])

    likely_lang = likely.get(language) or likely.get(base)
    if likely_lang:
        likely_parts = likely_lang.split("-")
        if len(likely_parts) >= 2 and len(likely_parts[1]) == 4:
            add(f"{likely_parts[0]}-{likely_parts[1]}")
        add(likely_parts[0])

    if script:
        add(f"{base}-{script}")
    add(base)

    # Common CLDR folder aliases.
    aliases = {
        "zh": "zh-Hans",
        "zh-Hans": "zh",
        "sr": "sr-Cyrl",
        "sr-Cyrl": "sr",
        "no": "nb",
        "nb": "no",
    }
    for item in list(candidates):
        add(aliases.get(item))
    add("en")
    return candidates


def _official_languages(pops: dict) -> list[tuple[int, float, str]]:
    ranked: list[tuple[int, float, str]] = []
    for language, meta in pops.items():
        status = meta.get("_officialStatus")
        if status == "official":
            rank = 2
        elif status == "de_facto_official":
            rank = 1
        else:
            continue
        ranked.append((rank, float(meta.get("_populationPercent") or 0), language))
    ranked.sort(reverse=True)
    return ranked


def pick_language(territory: str, info: dict, likely: dict[str, str]) -> str | None:
    """Pick the language used for the country's native name.

    Prefer the CLDR likely language of the territory when that language is
    official or de-facto official. Otherwise use the official language with
    the highest population share.
    """
    pops = info.get(territory, {}).get("languagePopulation", {})
    ranked = _official_languages(pops)
    likely_territory = likely.get(f"und-{territory}", "")
    likely_parts = likely_territory.split("-") if likely_territory else []
    likely_base = likely_parts[0] if likely_parts else ""
    likely_script = (
        likely_parts[1] if len(likely_parts) > 1 and len(likely_parts[1]) == 4 else ""
    )

    if likely_base:
        matches: list[str] = []
        for _, _, language in ranked:
            parts = language.replace("_", "-").split("-")
            base = parts[0]
            script = parts[1] if len(parts) > 1 and len(parts[1]) == 4 else ""
            if base != likely_base:
                continue
            if script and likely_script and script != likely_script:
                continue
            matches.append(language)
        if matches:
            return matches[0]
        # Likely language is widely used even if CLDR does not mark it official.
        if likely_base in {lang.split("_")[0] for lang in pops}:
            return likely_territory.replace("-", "_") if likely_script else likely_base

    if ranked:
        return ranked[0][2]

    fallback = [
        (float(meta.get("_populationPercent") or 0), language)
        for language, meta in pops.items()
    ]
    if not fallback:
        return None
    fallback.sort(reverse=True)
    return fallback[0][1]


def native_name(
    territory: str,
    language: str | None,
    likely: dict[str, str],
    english: dict[str, str],
) -> str:
    if language:
        for locale in locale_candidates(language, territory, likely):
            names = load_territories(locale)
            if names and territory in names:
                return names[territory]
    return english.get(territory, territory)


def dart_string(value: str) -> str:
    escaped = (
        value.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("$", "\\$")
        .replace("\n", "\\n")
    )
    return f"'{escaped}'"


def main() -> int:
    CACHE.mkdir(parents=True, exist_ok=True)
    territory_info = fetch_json(
        f"{CLDR_JSON}/cldr-core/supplemental/territoryInfo.json",
        CACHE / "territoryInfo.json",
    )
    likely_raw = fetch_json(
        f"{CLDR_JSON}/cldr-core/supplemental/likelySubtags.json",
        CACHE / "likelySubtags.json",
    )
    if territory_info is None or likely_raw is None:
        print("Failed to download CLDR supplemental data", file=sys.stderr)
        return 1

    info = territory_info["supplemental"]["territoryInfo"]
    likely = likely_raw["supplemental"]["likelySubtags"]

    localized: dict[str, dict[str, str]] = {}
    for locale in APP_LOCALES:
        names = load_territories(locale)
        if not names:
            print(f"Missing CLDR territories for {locale}", file=sys.stderr)
            return 1
        localized[locale] = names

    english = localized["en"]
    codes = sorted(
        code
        for code in english
        if code not in EXCLUDED_TERRITORIES and code.isalpha() and len(code) == 2
    )

    records: list[str] = []
    missing_native = 0
    for code in codes:
        language = pick_language(code, info, likely)
        native = native_name(code, language, likely, english)
        if native == english.get(code) and language not in (None, "en"):
            missing_native += 1
        motto = MOTTOS.get(code)
        motto_line = (
            f"    motto: {dart_string(motto)},\n" if motto else ""
        )
        records.append(
            "  {code}: PassportCountryRecord(\n"
            "    nativeName: {native},\n"
            "    en: {en},\n"
            "    es: {es},\n"
            "    de: {de},\n"
            "    fr: {fr},\n"
            "    ja: {ja},\n"
            "{motto}"
            "  )".format(
                code=dart_string(code),
                native=dart_string(native),
                en=dart_string(localized["en"].get(code, native)),
                es=dart_string(localized["es"].get(code, native)),
                de=dart_string(localized["de"].get(code, native)),
                fr=dart_string(localized["fr"].get(code, native)),
                ja=dart_string(localized["ja"].get(code, native)),
                motto=motto_line,
            )
        )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    body = ",\n".join(records)
    contents = f"""// GENERATED CODE - DO NOT EDIT BY HAND.
// Generated by tool/generate_passport_country_catalog.py
//
// Country names: Unicode CLDR, via unicode-org/cldr-json
//   https://github.com/unicode-org/cldr-json
//   Native name: CLDR territory name in the country's likely language
//   (CLDR likelySubtags), preferring that language when it is official.
//   Localized names: CLDR territories for en, es, de, fr, ja.
//
// Mottos: conservative curated list of official or well-established national
// mottos in the original language. Countries without a reliable official
// motto are omitted. Do not invent or approximate mottos.

class PassportCountryRecord {{
  final String nativeName;
  final String en;
  final String es;
  final String de;
  final String fr;
  final String ja;
  final String? motto;

  const PassportCountryRecord({{
    required this.nativeName,
    required this.en,
    required this.es,
    required this.de,
    required this.fr,
    required this.ja,
    this.motto,
  }});

  String localizedName(String languageCode) {{
    switch (languageCode) {{
      case 'es':
        return es;
      case 'de':
        return de;
      case 'fr':
        return fr;
      case 'ja':
        return ja;
      case 'en':
      default:
        return en;
    }}
  }}
}}

const Map<String, PassportCountryRecord> passportCountryCatalog =
    <String, PassportCountryRecord>{{
{body},
}};
"""
    OUT.write_text(contents, encoding="utf-8")
    print(f"Wrote {OUT} ({len(codes)} territories, {len(MOTTOS)} mottos)")
    print(f"Native names that fell back to English: {missing_native}")
    for sample in ("IT", "JP", "IS", "AR", "FR", "ES", "GR", "PH", "RS", "BA", "CN"):
        record_native = native_name(
            sample, pick_language(sample, info, likely), likely, english
        )
        print(
            f"  {sample}: native={record_native!r} "
            f"en={english.get(sample)!r} motto={MOTTOS.get(sample)!r} "
            f"lang={pick_language(sample, info, likely)!r}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
