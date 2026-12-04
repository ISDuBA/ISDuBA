-- This file is Free Software under the Apache-2.0 License
-- without warranty, see README.md and LICENSES/Apache-2.0.txt for details.
--
-- SPDX-License-Identifier: Apache-2.0
--
-- SPDX-FileCopyrightText: 2026 German Federal Office for Information Security (BSI) <https://www.bsi.bund.de>
-- Software-Engineering: 2026 Intevation GmbH <https://intevation.de>

CREATE TABLE downloads_daily (
    d_day timestamptz NOT NULL,
    feeds_id int REFERENCES feeds (id) ON DELETE SET NULL,
    total int NOT NULL,
    download_failed int NOT NULL,
    filename_failed int NOT NULL,
    schema_failed int NOT NULL,
    remote_failed int NOT NULL,
    checksum_failed int NOT NULL,
    signature_failed int NOT NULL,
    duplicate_failed int NOT NULL,
);

INSERT INTO downloads_daily
SELECT
    d_day,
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

