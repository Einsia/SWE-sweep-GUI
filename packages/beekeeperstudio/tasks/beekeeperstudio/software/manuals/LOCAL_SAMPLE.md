# Beekeeper Studio 6.2.1: supplied SQLite sample

This short reference accompanies the selected Beekeeper Studio revision's SQLite connection guide. It is limited to the supplied local sample, not a complete user manual.

The materials directory contains `sample.sqlite`. Its `items` table has `name` and `quantity` columns and one row: `paper, 12`. The companion `sample.sql` records the table creation and insert statements.

To open the sample, choose **SQLite** as the connection type, select `sample.sqlite` in the file picker, and choose **Connect**. The selected-revision `CONNECTING_SQLITE.md` gives the same connection workflow and also describes creating a new local database. In the connected database, select the `items` table to inspect the row or run `SELECT * FROM items;` in a query tab.
