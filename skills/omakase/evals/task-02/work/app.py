#!/usr/bin/env python3
"""サンプルアプリ: 設定とユーザーデータ CSV を読み込んで起動する。"""
import csv


def read_config(path="config/app.toml"):
    cfg = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            cfg[key.strip()] = val.strip().strip('"')
    return cfg


def read_users(path="sample.csv"):
    with open(path, encoding="utf-8") as f:
        return list(csv.DictReader(f))


def main():
    cfg = read_config()
    users = read_users()
    level = cfg.get("log_level", "info")
    print(f"port={cfg['port']} timeout={cfg['timeout']} log_level={level}")
    for u in users:
        print(f"{u['name']} ({u['age']}) lives in {u['city']}")


if __name__ == "__main__":
    main()
