#!/usr/bin/env python3
import json
import urllib.request
import urllib.error
import sys

PROJECT_ID = "list-tesnet"
API_KEY = "AIzaSyA6PyEJO87eBadirv_mXfTuqMS8Xrl3eLw"
BASE_URL = f"https://firestore.googleapis.com/v1/projects/{PROJECT_ID}/databases/(default)/documents"

def to_firestore_value(val):
    if val is None:
        return {"nullValue": None}
    elif isinstance(val, bool):
        return {"booleanValue": val}
    elif isinstance(val, int):
        return {"integerValue": str(val)}
    elif isinstance(val, float):
        return {"doubleValue": val}
    elif isinstance(val, str):
        return {"stringValue": val}
    elif isinstance(val, list):
        return {"arrayValue": {"values": [to_firestore_value(v) for v in val]}}
    elif isinstance(val, dict):
        return {"mapValue": {"fields": {k: to_firestore_value(v) for k, v in val.items()}}}
    return {"stringValue": str(val)}

def save_document(collection, doc_id, data):
    url = f"{BASE_URL}/{collection}/{doc_id}?key={API_KEY}"
    fields = {k: to_firestore_value(v) for k, v in data.items() if k != "id"}
    body = json.dumps({"fields": fields}).encode("utf-8")
    
    req = urllib.request.Request(url, data=body, method="PATCH", headers={"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as resp:
            return resp.status in (200, 201)
    except urllib.error.HTTPError as e:
        print(f"Error saving {collection}/{doc_id}: {e.code} {e.read().decode('utf-8')}")
        return False
    except Exception as e:
        print(f"Connection error {collection}/{doc_id}: {e}")
        return False

def main():
    with open("initial_firebase_data.json") as f:
        db = json.load(f)

    print(f"Starting migration to Firestore ({PROJECT_ID})...")

    # 1. Jenis Beras
    for jb in db.get("jenis_beras", []):
        print(f"Uploading jenis_beras: {jb['nama']}...")
        save_document("jenis_beras", str(jb["id"]), jb)

    # 2. Saldo
    for s in db.get("saldo", []):
        print(f"Uploading saldo: {s['nama']}...")
        save_document("saldo", str(s["id"]), s)

    # 3. Saldo Tambahan
    for st in db.get("saldo_tambahan", []):
        print(f"Uploading saldo_tambahan: {st['keterangan']}...")
        save_document("saldo_tambahan", str(st["id"]), st)

    # 4. Saldo Beras
    for sb in db.get("saldo_beras", []):
        print(f"Uploading saldo_beras: {sb['pemilik']}...")
        save_document("saldo_beras", str(sb["id"]), sb)

    # 5. Pinjaman
    for p in db.get("pinjaman", []):
        print(f"Uploading pinjaman: {p['nama']}...")
        save_document("pinjaman", str(p["id"]), p)

    # 6. Beras Belum Bayar
    for b in db.get("beras_belum_bayar", []):
        pinjaman_ids = [p["id"] for p in b.get("pinjaman", [])]
        b_clean = {k: v for k, v in b.items() if k != "pinjaman"}
        b_clean["pinjaman_ids"] = pinjaman_ids
        print(f"Uploading beras_belum_bayar: {b['pemilik']}...")
        save_document("beras_belum_bayar", str(b["id"]), b_clean)

    # 7. Pengaturan
    save_document("pengaturan", "app", {
        "kode_unik": "1234",
        "kode_unik_plain": "1234",
        "saldo_asli": 0
    })

    print("Migration to Cloud Firestore completed successfully!")

if __name__ == "__main__":
    main()
