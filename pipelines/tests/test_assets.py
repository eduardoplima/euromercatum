"""Trivial smoke test: verify that the hello asset materializes without error."""

from euromercatum_pipelines.assets import hello_euromercatum


def test_hello_euromercatum_returns_string() -> None:
    result = hello_euromercatum()
    assert isinstance(result, str)
    assert len(result) > 0
