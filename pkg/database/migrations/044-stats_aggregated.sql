-- This file is Free Software under the Apache-2.0 License
-- without warranty, see README.md and LICENSES/Apache-2.0.txt for details.
--
-- SPDX-License-Identifier: Apache-2.0
--
-- SPDX-FileCopyrightText: 2026 German Federal Office for Information Security (BSI) <https://www.bsi.bund.de>
-- Software-Engineering: 2026 Intevation GmbH <https://intevation.de>

CREATE TABLE downloads_daily (
    download_day date NOT NULL,
    feeds_id int,
    total int NOT NULL,
    download_failed int NOT NULL,
    filename_failed int NOT NULL,
    schema_failed int NOT NULL,
    remote_failed int NOT NULL,
    checksum_failed int NOT NULL,
    signature_failed int NOT NULL,
    duplicate_failed int NOT NULL
);

CREATE UNIQUE INDEX only_one_daily_row_per_feed ON downloads_daily (
    download_day, feeds_id
) NULLS NOT DISTINCT;

CREATE FUNCTION update_downloads_daily(
    from_day date, to_day date
) RETURNS void AS $$
    DELETE FROM downloads_daily WHERE download_day BETWEEN from_day AND to_day;
    INSERT INTO downloads_daily
    SELECT
        download_day,
        feeds_id,
        count(*),
        count(*) FILTER (WHERE download_failed),
        count(*) FILTER (WHERE filename_failed),
        count(*) FILTER (WHERE schema_failed),
        count(*) FILTER (WHERE remote_failed),
        count(*) FILTER (WHERE checksum_failed),
        count(*) FILTER (WHERE signature_failed),
        count(*) FILTER (WHERE duplicate_failed)
    FROM downloads
    WHERE
        time >= from_day AND time < (to_day + 1)
    GROUP BY 1, 2;
$$ LANGUAGE sql IMMUTABLE;

GRANT INSERT, DELETE, SELECT, UPDATE ON downloads_daily TO {{ .User | sanitize }};