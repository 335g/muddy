#!/usr/bin/env python3
import csv
import unittest


def read_config():
    cfg = {}
    with open("config/app.toml", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, val = line.split("=", 1)
            cfg[key.strip()] = val.strip().strip('"')
    return cfg


def read_readme():
    with open("README.md", encoding="utf-8") as f:
        return f.read()


def read_users():
    with open("sample.csv", encoding="utf-8") as f:
        return list(csv.DictReader(f))


class TestConfig(unittest.TestCase):
    def test_port_is_9000(self):
        self.assertEqual(read_config()["port"], "9000")

    def test_timeout_defaults_to_30(self):
        self.assertEqual(read_config()["timeout"], "30")

    def test_log_level_present(self):
        self.assertIn("log_level", read_config())


class TestDocs(unittest.TestCase):
    def test_readme_mentions_9000(self):
        self.assertIn("9000", read_readme())


class TestData(unittest.TestCase):
    def test_csv_loads_three_rows(self):
        users = read_users()
        self.assertEqual(len(users), 3)
        self.assertEqual(users[0], {"name": "Alice", "age": "30", "city": "Tokyo"})


if __name__ == "__main__":
    unittest.main()
