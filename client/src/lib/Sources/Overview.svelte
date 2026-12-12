<!--
 This file is Free Software under the Apache-2.0 License
 without warranty, see README.md and LICENSES/Apache-2.0.txt for details.

 SPDX-License-Identifier: Apache-2.0

 SPDX-FileCopyrightText: 2024 German Federal Office for Information Security (BSI) <https://www.bsi.bund.de>
 Software-Engineering: 2024 Intevation GmbH <https://intevation.de>
-->

<script lang="ts">
  import { Badge, Button, Spinner, TableBodyCell } from "flowbite-svelte";
  import SectionHeader from "#lib/SectionHeader.svelte";
  import { push } from "#routes/router.svelte.ts";
  import ErrorMessage from "#lib/Errors/ErrorMessage.svelte";
  import { type ErrorDetails, getErrorDetails } from "#lib/Errors/error.ts";
  import { tdClass } from "#lib/Table/defaults.ts";
  import { request } from "#lib/request.ts";
  import { onDestroy, onMount } from "svelte";
  import CustomTable from "#lib/Table/CustomTable.svelte";
  import { type Source, fetchSources } from "#lib/Sources/source.ts";
  import { appStore } from "#lib/store.svelte.ts";
  import { DAY_MS } from "#lib/time.ts";
  import ImportStats from "#lib/Statistics/ImportStats.svelte";
  import SourceBasicStats from "./SourceBasicStats.svelte";
  import { ArrowOutUpSquareHalf, Circle, GitRepoForked, Plus } from "@boxicons/svelte";

  const shortLoadInterval = 5;

  let messageError: ErrorDetails | null = $state(null);
  let sourcesError: ErrorDetails | null = $state(null);

  let loadingSources: boolean = $state(false);

  let sources: Source[] = $state([]);
  let statsComponents: { [idToRole: string]: SourceBasicStats } = $state({});
  let orderBy: string[] = $state([]);

  const compareSourcesByQueue = (a: Source, b: Source): 1 | -1 | 0 => {
    if (a.stats && b.stats) {
      return a.stats.waiting > b.stats.waiting ? -1 : 1;
    }
    return 0;
  };

  const compareSourcesByDownloading = (a: Source, b: Source): 1 | -1 | 0 => {
    if (a.stats && b.stats) {
      return a.stats.downloading > b.stats.downloading ? -1 : 1;
    }
    return 0;
  };

  const compareSources = (a: Source, b: Source, orders: string[]): 1 | -1 | 0 => {
    const order = orders[0];
    const attr = order.startsWith("-") ? order.replace("-", "") : order;
    // The source for manual imports has value "manual.invalid" for the domain which is not displayed to the user (or displayed as empty string)
    let attrA = a[attr];
    let attrB = b[attr];
    if (a[attr] === "manual.invalid") {
      attrA = "";
      attrB = "";
    }
    let stateResult;
    if (order === "stats") {
      stateResult = compareSourcesByDownloading(a, b);
      if (stateResult === 0) {
        stateResult = compareSourcesByQueue(a, b);
      }
      return stateResult;
    }
    const attributes = [attrA, attrB];
    if (stateResult === 0 || attrA === attrB) {
      if (orders.length === 1) return 0;
      return compareSources(a, b, orders.slice(1));
    }
    if (typeof attrA === "string") {
      attributes[0] = attributes[0].toLowerCase();
      attributes[1] = attributes[1].toLowerCase();
    }
    const sorted = attributes.sort();
    if (order.startsWith("-")) {
      sorted.reverse();
    }
    if ((typeof attrA === "string" && sorted[0] === attrA.toLowerCase()) || sorted[0] === attrA)
      return -1;
    return 1;
  };

  const sortSources = (attributes: string[], sources: Source[]): Source[] => {
    return sources.toSorted((a, b) => {
      return compareSources(a, b, attributes);
    });
  };

  let orderedSources: Source[] = $derived.by(() => {
    if (orderBy.length === 0) return sources;
    const sortedSources: Source[] = $state.snapshot(sources);
    return sortSources($state.snapshot(orderBy), sortedSources);
  });

  async function getMessage() {
    const response = await request("api/sources/message", "GET");
    if (response.ok) {
      return response.content;
    } else {
      messageError = getErrorDetails(`Couldn't load default message`, response);
    }
    return new Map<string, [string]>();
  }

  let sourceUpdate = setInterval(async () => {
    if (appStore.isAuditor() || appStore.isEditor() || appStore.isSourceManager()) {
      getSources();
    }
  }, shortLoadInterval * 1000);

  const getSources = async () => {
    loadingSources = true;
    const result = await fetchSources(true, true);
    loadingSources = false;
    if (result.ok) {
      sources = result.value;
    } else {
      sources = [];
      sourcesError = result.error;
    }
  };

  $effect(() => {
    const customInterval = appStore.getImportStatsInterval() / 1_000_000;
    // If not a positve number, disable requests for download numbers
    if (customInterval <= 0) {
      return;
    }

    const importStatsUpdate = setInterval(() => {
      for (const comp of Object.values(statsComponents)) {
        void comp.reload();
      }
    }, customInterval);

    return () => {
      clearInterval(importStatsUpdate);
    };
  });

  let tableHeaders = $derived([
    { label: "", attribute: "icon" },
    { label: "Name", attribute: "name", sortable: true },
    { label: "Domain/PMD", attribute: "url", sortable: true },
    { label: "Active", attribute: "active", sortable: true },
    { label: "Loading/Queued", attribute: "stats", sortable: true },
    { label: "Healthy", attribute: "healthy", sortable: true },
    ...(appStore.getImportStatsInterval() > 0
      ? [
          {
            label: "Imported (last 24h)",
            attribute: "statsHistory",
            progressDuration: appStore.getImportStatsInterval() / 1_000_000_000
          }
        ]
      : [])
  ]);

  onMount(async () => {
    if (appStore.isAuditor() || appStore.isEditor() || appStore.isSourceManager()) {
      await getSources();
    }
  });

  onDestroy(() => {
    clearInterval(sourceUpdate);
  });
</script>

<svelte:head>
  <title>Sources</title>
</svelte:head>

<div>
  <SectionHeader title="Sources"></SectionHeader>
  <div class="flex flex-col gap-4">
    {#if appStore.getImportStatsInterval() > 0}
      <ImportStats
        axes={[{ label: "Imports", types: ["imports"] }]}
        divContainerClass="mb-4"
        title=""
      ></ImportStats>
    {/if}

    {#if appStore.isImporter()}
      <Button href="/#/sources/upload" class="my-2 w-fit" color="primary">
        <ArrowOutUpSquareHalf />
        <span class="ml-1">Upload documents</span>
      </Button>
    {/if}
    {#if appStore.isAuditor() || appStore.isEditor() || appStore.isSourceManager()}
      <CustomTable title="CSAF Provider" headers={tableHeaders} bind:orderBy>
        {#snippet mainSlot()}
          {#each orderedSources as source, index (index)}
            <tr
              onclick={() => {
                if (appStore.isSourceManager()) {
                  push(`/sources/${source.id}`);
                }
              }}
              onblur={() => {}}
              onfocus={() => {}}
              class={appStore.isSourceManager() ? "cursor-pointer" : ""}
            >
              <TableBodyCell class="w-fit max-w-10">
                <GitRepoForked />
              </TableBodyCell>
              <TableBodyCell class={`${tdClass} break-words hyphens-auto`}>
                <div class="whitespace-break-spaces">
                  <span>{source.name}</span>
                  {#if source.attention}
                    <Badge class="min-w-fit">Source changed</Badge>
                  {/if}
                </div>
              </TableBodyCell>
              {#if source.id !== 0}
                <TableBodyCell class={`${tdClass} break-all whitespace-normal`}>
                  {source.url}
                </TableBodyCell>
                <TableBodyCell class={tdClass}>
                  <Circle pack={source.active ? "filled" : "basic"} />
                </TableBodyCell>
                <TableBodyCell class={tdClass}>
                  {source.stats?.downloading}/{source.stats?.waiting}
                </TableBodyCell>
                <TableBodyCell class={tdClass}>
                  <Circle pack={source.healthy ? "filled" : "basic"} />
                </TableBodyCell>
              {:else}
                <TableBodyCell class={tdClass}></TableBodyCell>
                <TableBodyCell class={tdClass}></TableBodyCell>
                <TableBodyCell class={tdClass}></TableBodyCell>
                <TableBodyCell class={tdClass}></TableBodyCell>
              {/if}
              {#if appStore.getImportStatsInterval() > 0}
                <TableBodyCell class={tdClass}>
                  {#if source.id !== undefined}
                    {@const yesterday = Date.now() - DAY_MS}
                    <SourceBasicStats
                      bind:this={statsComponents[`${source.id}full`]}
                      sourceID={source.id}
                    ></SourceBasicStats>
                    (<SourceBasicStats
                      bind:this={statsComponents[`${source.id}last`]}
                      from={new Date(yesterday)}
                      sourceID={source.id}
                    ></SourceBasicStats>)
                  {/if}
                </TableBodyCell>
              {/if}
            </tr>
          {/each}
        {/snippet}
        {#snippet bottomSlot()}
          <div>
            <div
              class:invisible={!loadingSources}
              class={loadingSources ? "loadingFadeIn" : ""}
              class:mb-4={true}
            >
              Loading ...
              <Spinner color="gray" size="4"></Spinner>
            </div>
            {#if appStore.isSourceManager()}
              <Button href="/#/sources/new" class="mb-2" color="primary">
                <Plus />
                <span class="ml-1">Add source</span>
              </Button>
            {/if}
            <ErrorMessage error={sourcesError}></ErrorMessage>
          </div>
        {/snippet}
      </CustomTable>
    {/if}
    {#await getMessage() then resp}
      {#if resp.message}
        {#if !appStore.isSourceManager() && !appStore.isImporter()}
          {resp.message}
        {/if}
      {/if}
    {/await}
    <ErrorMessage error={sourcesError}></ErrorMessage>
    <ErrorMessage error={messageError}></ErrorMessage>
  </div>
</div>
