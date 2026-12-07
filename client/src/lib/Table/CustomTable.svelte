<!--
 This file is Free Software under the Apache-2.0 License
 without warranty, see README.md and LICENSES/Apache-2.0.txt for details.

 SPDX-License-Identifier: Apache-2.0

 SPDX-FileCopyrightText: 2024 German Federal Office for Information Security (BSI) <https://www.bsi.bund.de>
 Software-Engineering: 2024 Intevation GmbH <https://intevation.de>
-->

<script lang="ts">
  import SectionHeader from "#lib/SectionHeader.svelte";
  import { Table, TableBody, TableHead, TableHeadCell } from "flowbite-svelte";
  import { getColumnOrder, tablePadding, type TableHeader } from "./defaults";
  import type { Snippet } from "svelte";
  import { ArrowDownAZ, ArrowUpAZ } from "@boxicons/svelte";
  interface Props {
    title?: string;
    headers?: TableHeader[];
    hoverable?: boolean;
    stickyHeaders?: boolean;
    striped?: boolean;
    containerClass?: string;
    tableContainerClass?: string;
    tableClass?: string;
    orderBy?: string[];
    tableHeadSlot?: Snippet;
    bottomSlot?: Snippet;
    headerRightSlot?: Snippet;
    mainSlot: Snippet;
    topSlot?: Snippet;
  }
  let {
    title = undefined,
    headers = undefined,
    hoverable = true,
    stickyHeaders = false,
    striped = true,
    containerClass = "mb-6",
    tableClass = "h-fit w-fit border-separate border-spacing-0",
    tableContainerClass = "relative",
    orderBy = $bindable([]),
    tableHeadSlot = undefined,
    bottomSlot = undefined,
    headerRightSlot = undefined,
    mainSlot,
    topSlot = undefined
  }: Props = $props();

  const uid = $props.id();

  const onClickedTableHeader = (header: TableHeader) => {
    if (header.sortable && header.attribute) {
      const index = orderBy.findIndex((c) => c === header.attribute);
      const minusIndex = orderBy.findIndex((c) => c === `-${header.attribute}`);
      if (index === -1 && minusIndex === -1) {
        orderBy.push(header.attribute);
      } else if (index !== -1) {
        orderBy[index] = `-${header.attribute}`;
      } else if (minusIndex !== -1) {
        orderBy = orderBy.toSpliced(minusIndex, 1);
      }
    }
  };
</script>

<div class={containerClass}>
  {#if title}
    <SectionHeader {title}>
      {#snippet rightSlot()}
        <div>
          {#if headerRightSlot}
            {@render headerRightSlot()}
          {/if}
        </div>
      {/snippet}
    </SectionHeader>
  {/if}
  {#if topSlot}
    {@render topSlot()}
  {/if}
  <Table
    classes={{
      div: tableContainerClass
    }}
    class={tableClass}
    {hoverable}
    border={false}
    {striped}
  >
    <TableHead
      class={stickyHeaders ? "sticky top-[0] bg-white dark:bg-gray-800" : "dark:bg-gray-800"}
    >
      {#if tableHeadSlot}
        {@render tableHeadSlot()}
      {:else if headers}
        {#each headers as header, i (`customtable-${uid}-${i}`)}
          <TableHeadCell
            class={header.class ?? tablePadding + (header.sortable ? " cursor-pointer" : "")}
            onclick={() => {
              onClickedTableHeader(header);
            }}
          >
            <div class="flex items-center gap-2">
              <div>{header.label}</div>
              <div class="flex items-center gap-1">
                {#if header.attribute !== undefined && orderBy.includes(header.attribute)}
                  <ArrowDownAZ />
                {:else if header.attribute !== undefined && orderBy.includes(`-${header.attribute}`)}
                  <ArrowUpAZ />
                {/if}
                <div>{getColumnOrder(orderBy, header.attribute ?? "")}</div>
              </div>
            </div>
            {#if header.progressDuration}
              <div class="mt-1 h-1 min-h-1">
                <div class="progressmeter">
                  <span class="w-full">
                    <span
                      style="animation-duration: {header.progressDuration}s"
                      class="infiniteprogress bg-primary-500"
                    ></span>
                  </span>
                </div>
              </div>
            {/if}
          </TableHeadCell>
        {/each}
      {/if}
    </TableHead>
    <TableBody>
      {@render mainSlot()}
    </TableBody>
  </Table>
  <div class="mt-2">
    {#if bottomSlot}
      {@render bottomSlot()}
    {/if}
  </div>
</div>
