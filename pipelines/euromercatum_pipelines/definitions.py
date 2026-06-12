"""Dagster Definitions — top-level entry point for all code locations."""

from dagster import Definitions, load_assets_from_modules

from euromercatum_pipelines import assets

all_assets = load_assets_from_modules([assets])

defs = Definitions(assets=all_assets)
