// This file is Free Software under the Apache-2.0 License
// without warranty, see README.md and LICENSES/Apache-2.0.txt for details.
//
// SPDX-License-Identifier: Apache-2.0
//
// SPDX-FileCopyrightText: 2026 German Federal Office for Information Security (BSI) <https://www.bsi.bund.de>
// Software-Engineering: 2026 Intevation GmbH <https://intevation.de>

// Package statsaggregator aggregates per-day download statistics.
package statsaggregator

import (
	"context"
	"log/slog"
	"time"

	"github.com/ISDuBA/ISDuBA/pkg/config"
	"github.com/ISDuBA/ISDuBA/pkg/database"
	"github.com/jackc/pgx/v5/pgxpool"
)

const (
	firstDaySQL  = `SELECT (min(time) AT TIME ZONE $1)::date FROM downloads`
	lastDaySQL   = `SELECT max(download_day) FROM downloads_daily`
	aggregateSQL = `SELECT aggregate_downloads_daily($1, $2, $3)`
)

// StatsAggregator aggregates per-day stats from downloads to downloads_daily table.
type StatsAggregator struct {
	cfg *config.StatsAggregator
	db  *database.DB
}

// NewStatsAggregator creates a new StatsAggregator.
func NewStatsAggregator(cfg *config.StatsAggregator, db *database.DB) *StatsAggregator {
	return &StatsAggregator{cfg: cfg, db: db}
}

// Run runs a stats aggregator.
// TODO
func (sa *StatsAggregator) Run(ctx context.Context) {
	ticker := time.NewTicker(sa.cfg.Interval)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-ticker.C:
			if err := sa.aggregate(ctx); err != nil {
				slog.Error("Aggregating downloads stats failed", "error", err)
			}
		}
	}
}

func (sa *StatsAggregator) aggregate(ctx context.Context) error {
	return sa.db.Run(ctx, func(saCtx context.Context, conn *pgxpool.Conn) error {
		var day *time.Time
		if err := conn.QueryRow(saCtx, lastDaySQL).Scan(&day); err != nil {
			return err
		}
		var fromDay time.Time
		if day != nil {
			fromDay = day.AddDate(0, 0, 1)
		} else {
			if err := conn.QueryRow(saCtx, firstDaySQL, sa.cfg.Timezone).Scan(&day); err != nil {
				return err
			}
			if day == nil {
				return nil
			}
			fromDay = *day
		}

		y, m, d := time.Now().Add(-sa.cfg.Delay).In(sa.cfg.Location).Date()
		current_day := time.Date(y, m, d, 0, 0, 0, 0, time.UTC)

		for fromDay.Before(current_day) {
			toDay := fromDay.AddDate(0, 0, sa.cfg.BatchSize)
			if toDay.After(current_day) {
				toDay = current_day
			}
			if _, err := conn.Exec(saCtx, aggregateSQL, sa.dayInTimezone(fromDay), sa.dayInTimezone(toDay), sa.cfg.Timezone); err != nil {
				return err
			}
			slog.Debug("Aggregated downloads stats", "from", fromDay.Format(time.DateOnly), "to", toDay.AddDate(0, 0, -1).Format(time.DateOnly))
			fromDay = toDay
		}
		return nil
	}, 0)
}

func (sa *StatsAggregator) dayInTimezone(day time.Time) time.Time {
	return time.Date(day.Year(), day.Month(), day.Day(), 0, 0, 0, 0, sa.cfg.Location)
}
