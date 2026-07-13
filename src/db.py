"""Postgres connection from DATABASE_URL in .env."""
# ^ Module docstring: a short note describing what this whole file does.

import os                              # Standard library: lets us read environment variables (like DATABASE_URL).
from pathlib import Path              # Standard library: an easy, cross-platform way to work with file paths.

import psycopg2                        # Third-party driver that lets Python talk to a PostgreSQL database.
from dotenv import load_dotenv        # Helper that reads a ".env" file and loads its values as environment variables.

PROJECT_ROOT = Path(__file__).resolve().parent.parent  # Figure out the project's top folder: this file -> src/ -> project root.
load_dotenv(PROJECT_ROOT / ".env")    # Load the ".env" file sitting in the project root so DATABASE_URL becomes available.


def get_connection():                              # Define a function that opens and returns a database connection.
    url = os.environ.get("DATABASE_URL")           # Read the DATABASE_URL value from the environment (came from .env).
    if not url:                                    # If the URL is missing or empty (was never set)...
        raise RuntimeError("DATABASE_URL is not set. Copy .env.example to .env and fill it in.")  # ...stop and show a helpful error.
    return psycopg2.connect(url)                   # Use the URL to connect to Postgres and hand the connection back to the caller.
