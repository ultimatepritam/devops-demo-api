import unittest
from unittest.mock import patch

import redis

import app as app_module


class FakeRedis:
    def __init__(self):
        self.value = 0

    def incr(self, _key):
        self.value += 1
        return self.value


class BrokenRedis:
    def incr(self, _key):
        raise redis.RedisError("connection refused")


class ApiTestCase(unittest.TestCase):
    def setUp(self):
        app_module.app.config["TESTING"] = True
        self.client = app_module.app.test_client()

    def test_health(self):
        response = self.client.get("/health")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.get_json(), {"status": "ok"})

    def test_hello(self):
        response = self.client.get("/hello")

        self.assertEqual(response.status_code, 200)
        self.assertEqual(
            response.get_json(),
            {"message": "Hello from the DevOps demo API"},
        )

    def test_version(self):
        response = self.client.get("/version")

        self.assertEqual(response.status_code, 200)
        self.assertIn("version", response.get_json())

    def test_visits_increments_counter(self):
        fake_redis = FakeRedis()

        with patch.object(app_module, "redis_client", fake_redis):
            first = self.client.get("/visits")
            second = self.client.get("/visits")

        self.assertEqual(first.get_json(), {"visits": 1})
        self.assertEqual(second.get_json(), {"visits": 2})

    def test_visits_reports_dependency_failure(self):
        with patch.object(app_module, "redis_client", BrokenRedis()):
            response = self.client.get("/visits")

        self.assertEqual(response.status_code, 503)
        self.assertEqual(response.get_json()["error"], "Redis is unavailable")


if __name__ == "__main__":
    unittest.main()
