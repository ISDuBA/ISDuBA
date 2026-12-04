-- This file is Free Software under the Apache-2.0 License
-- without warranty, see README.md and LICENSES/Apache-2.0.txt for details.
--
-- SPDX-License-Identifier: Apache-2.0
--
-- SPDX-FileCopyrightText: 2026 German Federal Office for Information Security (BSI) <https://www.bsi.bund.de>
-- Software-Engineering: 2026 Intevation GmbH <https://intevation.de>

CREATE OR REPLACE FUNCTION max_cvss2_score(jsonb) RETURNS float AS $$
    SELECT max(a::float) FROM
        jsonb_path_query($1,
            CASE $1 #>> '{document,csaf_version}'
                WHEN '2.1' THEN  '$.vulnerabilities[*].metrics[*].content.cvss_v2.baseScore'::jsonpath
                ELSE '$.vulnerabilities[*].scores[*].cvss_v2.baseScore'::jsonpath
            END) a
$$ LANGUAGE SQL IMMUTABLE;

CREATE OR REPLACE FUNCTION max_cvss3_score(jsonb) RETURNS float AS $$
    SELECT max(a::float) FROM
        jsonb_path_query($1,
            CASE $1 #>> '{document,csaf_version}'
                WHEN '2.1' THEN  '$.vulnerabilities[*].metrics[*].content.cvss_v3.baseScore'::jsonpath
                ELSE '$.vulnerabilities[*].scores[*].cvss_v3.baseScore'::jsonpath
            END) a
$$ LANGUAGE SQL IMMUTABLE;

CREATE FUNCTION max_cvss4_score(jsonb) RETURNS float AS $$
    SELECT max(a::float) FROM
        jsonb_path_query(
            $1, '$.vulnerabilities[*].metrics[*].content.cvss_v4.baseScore') a
$$ LANGUAGE SQL IMMUTABLE;

ALTER TABLE DOCUMENTS
ALTER COLUMN CVSS_V2_SCORE SET EXPRESSION AS (max_cvss2_score(DOCUMENT)),
ALTER COLUMN CVSS_V3_SCORE SET EXPRESSION AS (max_cvss3_score(DOCUMENT)),
ALTER COLUMN CRITICAL SET EXPRESSION AS (
    coalesce(
        max_cvss4_score(DOCUMENT),
        max_cvss3_score(DOCUMENT),
        max_cvss2_score(DOCUMENT)
    )
),
ADD COLUMN CVSS_V4_SCORE float GENERATED ALWAYS AS (
    max_cvss4_score(DOCUMENT)
) STORED;

CREATE INDEX DOCUMENTS_CVSS4_IDX ON DOCUMENTS (
    coalesce(CVSS_V4_SCORE, '0'::double precision) DESC
);
