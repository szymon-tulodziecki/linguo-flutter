import json
import re
import sys
import time
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

TU = Path(__file__).resolve().parent
ENV = TU.parents[1] / ".env"
POWTORZENIA = 3
PACZKA = 10


def konfiguracja():
    pary = dict(l.split("=", 1) for l in ENV.read_text().splitlines() if "=" in l and not l.startswith("#"))
    return pary["SUPABASE_URL"].strip(), pary["SUPABASE_PUBLISHABLE_KEY"].strip()


def zapytanie(url, dane=None, naglowki=None):
    tresc = json.dumps(dane).encode() if dane is not None else None
    req = urllib.request.Request(url, data=tresc, headers={"Content-Type": "application/json", **(naglowki or {})})
    with urllib.request.urlopen(req, timeout=90) as odp:
        return json.loads(odp.read())


def mymemory(slowo):
    q = urllib.parse.urlencode({"q": slowo, "langpair": "en|pl"})
    return zapytanie(f"https://api.mymemory.translated.net/get?{q}")["responseData"]["translatedText"]


def model(adres, klucz, token, paczka):
    odp = zapytanie(
        f"{adres}/functions/v1/translate-words",
        {"source": "en", "target": "pl", "words": [{"word": p["slowo"], "sentence": p["zdanie"], "rewrite": False} for p in paczka]},
        {"apikey": klucz, "Authorization": f"Bearer {token}"},
    )
    karty = {k["id"]: k for k in odp["cards"]}
    return [karty.get(i, {}) for i in range(len(paczka))]


def trafione(tlumaczenie, poprawne):
    if not tlumaczenie:
        return False
    tekst = " " + re.sub(r"[^\w\s]", " ", tlumaczenie.lower()) + " "
    return any(f" {p} " in re.sub(r"\s+", " ", tekst) for p in poprawne)


def main():
    przyklady = json.loads((TU / "przyklady.json").read_text())
    adres, klucz = konfiguracja()
    token = zapytanie(f"{adres}/auth/v1/signup", {}, {"apikey": klucz})["access_token"]
    bez = {s: mymemory(s) for s in dict.fromkeys(p["slowo"] for p in przyklady)}
    przebiegi = []
    for _ in range(POWTORZENIA):
        wynik = []
        for znaczenie in (0, 1):
            grupa = przyklady[znaczenie::2]
            for i in range(0, len(grupa), PACZKA):
                wynik += list(zip(grupa[i:i + PACZKA], model(adres, klucz, token, grupa[i:i + PACZKA])))
        przebiegi.append({p["zdanie"]: k for p, k in wynik})
        time.sleep(2)
    wiersze = []
    for p in przyklady:
        karty = [przebieg[p["zdanie"]] for przebieg in przebiegi]
        w = [k.get("translation") for k in karty]
        wiersze.append({**p, "bez_kontekstu": bez[p["slowo"]], "bez_kontekstu_trafione": trafione(bez[p["slowo"]], p["poprawne"]),
                        "w_zdaniu": w, "w_zdaniu_trafione": [trafione(t, p["poprawne"]) for t in w],
                        "forma_podstawowa": [k.get("lemma") for k in karty], "czesc_mowy_modelu": [k.get("partOfSpeech") for k in karty]})
    n = len(wiersze)
    podsumowanie = {
        "data": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "przyklady": n, "slowa": n // 2, "powtorzenia": POWTORZENIA,
        "bez_kontekstu_trafione": sum(w["bez_kontekstu_trafione"] for w in wiersze),
        "w_zdaniu_trafione_na_przebieg": [sum(w["w_zdaniu_trafione"][i] for w in wiersze) for i in range(POWTORZENIA)],
        "w_zdaniu_trafione_we_wszystkich": sum(all(w["w_zdaniu_trafione"]) for w in wiersze),
        "slowa_z_oboma_znaczeniami_bez_kontekstu": sum(1 for a, b in zip(wiersze[::2], wiersze[1::2]) if a["bez_kontekstu_trafione"] and b["bez_kontekstu_trafione"]),
        "forma_podstawowa_zgodna_na_przebieg": [sum((w["forma_podstawowa"][i] or "").lower() == w["slowo"] for w in wiersze) for i in range(POWTORZENIA)],
        "czesc_mowy_zgodna_na_przebieg": [sum(w["czesc_mowy_modelu"][i] == w["czesc_mowy"] for w in wiersze) for i in range(POWTORZENIA)],
        "slowa_z_oboma_znaczeniami_w_zdaniu": [sum(1 for a, b in zip(wiersze[::2], wiersze[1::2]) if a["w_zdaniu_trafione"][i] and b["w_zdaniu_trafione"][i]) for i in range(POWTORZENIA)],
    }
    (TU / "wyniki.json").write_text(json.dumps({"podsumowanie": podsumowanie, "wiersze": wiersze}, ensure_ascii=False, indent=2) + "\n")
    print(json.dumps(podsumowanie, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    sys.exit(main())
