import pytest

from dq.db import connect


@pytest.fixture(scope="session")
def conn():
    with connect() as connection:
        yield connection
