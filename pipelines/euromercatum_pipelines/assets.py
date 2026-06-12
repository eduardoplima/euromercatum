"""Hello-world asset to verify the Dagster setup loads correctly."""

from dagster import asset


@asset
def hello_euromercatum() -> str:
    """Placeholder asset. Remove once real ingestion assets are wired up."""
    return "euromercatum pipelines are alive"
