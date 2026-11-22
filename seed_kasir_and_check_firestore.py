#!/usr/bin/env python3
import json
import urllib.request
import urllib.error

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
            print(f"Saved {collection}/{doc_id}: {resp.status}")
            return resp.status in (200, 201)
    except urllib.error.HTTPError as e:
        print(f"Error saving {collection}/{doc_id}: {e.code} {e.read().decode('utf-8')}")
        return False
    except Exception as e:
        print(f"Connection error {collection}/{doc_id}: {e}")
        return False

sample_kasir = [
    {
        "id": 1,
        "tipe": "jual",
        "jenis_beras_id": 1,
        "nama_pihak": "Toko Barokah Beras",
        "berat": 250.0,
        "harga_per_kg": 13500,
        "total": 3375000,
        "catatan": "Penjualan beras Ramos partai kecil",
        "created_at": "2026-11-19T08:30:00.000Z"
    },
    {
        "id": 2,
        "tipe": "beli",
        "jenis_beras_id": 2,
        "nama_pihak": "Pak Haji Sanusi (Petani)",
        "berat": 500.0,
        "harga_per_kg": 11500,
        "total": 5750000,
        "catatan": "Pembelian gabah/beras panen sawah barat",
        "created_at": "2026-11-19T09:15:00.000Z"
    },
    {
        "id": 3,
        "tipe": "jual",
        "jenis_beras_id": 3,
        "nama_pihak": "Ibu Hj. Maryam (Warung)",
        "berat": 100.0,
        "harga_per_kg": 14000,
        "total": 1400000,
        "catatan": "Beras pandan wangi 4 karung",
        "created_at": "2026-11-19T10:45:00.000Z"
    },
    {
        "id": 4,
        "tipe": "beli",
        "jenis_beras_id": 1,
        "nama_pihak": "Kelompok Tani Subur",
        "berat": 800.0,
        "harga_per_kg": 11000,
        "total": 8800000,
        "catatan": "Pasokan panen pagi",
        "created_at": "2026-11-19T11:20:00.000Z"
    }
]

for k in sample_kasir:
    save_document("transaksi_kasir", str(k["id"]), k)

print("Done seeding transaksi_kasir to Firestore!")
