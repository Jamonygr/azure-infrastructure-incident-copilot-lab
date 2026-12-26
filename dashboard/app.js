(() => {
  "use strict";
  const get = id => document.getElementById(id);
  const put = (id, value) => { get(id).textContent = value; };
  const make = (name, value, cls) => {
    const n = document.createElement(name);
    if (value !== undefined) n.textContent = value;
    if (cls) n.className = cls;
    return n;
  };
  const bytes = Uint8Array.from(atob(get("caseData").textContent), c => c.charCodeAt(0));
  const { mode, stage, run, case: incident, created } = JSON.parse(new TextDecoder().decode(bytes));
  const incidentNow = stage === "Incident";
  const baseline = stage === "Baseline";
  const measurement = run.checks[stage];
  const review = run.review;
  const records = incident.records;
  const verified = !!review && review.status === "review" && review.fix === "restore_link";
  const simulated = mode !== "azure";
  const reviewable = incidentNow && verified && mode !== "demo";
  const source = id => {
    const record = records.find(r => r.id === id);
    if (!record) return;
    put("recordHeading", record.id + " · " + record.source);
    put("source", "Synthetic record · " + record.summary);
    put("raw", JSON.stringify(record, null, 2));
    get("inspector").showModal();
  };
  const cite = id => {
    const btn = make("button", id);
    btn.setAttribute("aria-label", "Inspect " + id);
    btn.onclick = () => source(id);
    return btn;
  };
  get("dismiss").onclick = () => get("inspector").close();
  function show(view) {
    for (const section of document.querySelectorAll("main > section")) section.hidden = section.id !== view;
    for (const tab of document.querySelectorAll("nav button")) {
      if (tab.dataset.view === view) tab.setAttribute("aria-current", "page");
      else tab.removeAttribute("aria-current");
    }
    const selected = document.querySelector("nav [aria-current]");
    selected.focus({preventScroll:true});
    window.scrollTo(0,0);
  }
  for (const btn of document.querySelectorAll("[data-view]")) btn.onclick = () => show(btn.dataset.view);
  document.body.classList.toggle("fault", incidentNow);
  put("mode", {demo:"Synthetic preview", offline:"Offline Terraform", azure:"Azure observation"}[mode]);
  put("heading", incidentNow ? incident.title : baseline ? "Private path established" : "Private connectivity restored");
  put("state", incidentNow ? "Investigating" : baseline ? "Baseline" : "Checks passed");
  put("subtitle", incidentNow ? incident.impact : baseline ?
    "Save these checks for comparison. The DNS link is present and the private path works." :
    "The hostname matches the private endpoint again. Confirm the final Terraform plan has no changes.");
  put("count", records.length);
  put("mapLabel", simulated ? "SIMULATED" : "VM PROBE");
  put("peIp", measurement.expected);
  put("mapDesc", "The VM connects to Blob using a private endpoint. The private DNS zone link is " +
    (measurement.link ? "present." : "missing. The VM does not use a public fallback."));
  put("linkLabel", measurement.link ? "VNet linked" : "Link missing");
  if (incidentNow) {
    const target = get("dnsTarget");
    target.setAttribute("role","button");
    target.setAttribute("tabindex","0");
    target.setAttribute("aria-label","Inspect the link deletion in ACT-07");
    target.onclick = () => source("ACT-07");
    target.onkeydown = event => {
      if (event.key === "Enter" || event.key === " ") {
        event.preventDefault();
        source("ACT-07");
      }
    };
  }
  get("linkIcon").setAttribute("d", measurement.link ? "M-6 0L-2 5L6-5" : "M-5-5L5 5M-5 5L5-5");
  put("mapNote", "VM answer · " + (measurement.answer || "No IPv4 answer") + "   /   TLS " + measurement.tls);
  get("pathRecord").textContent = stage === "Recovery" ? "Compare checks →" : "Inspect synthetic probe →";
  get("pathRecord").onclick = () => stage === "Recovery" ? show("verify") : source(baseline ? "MON-01" : "MON-03");
  put("engine", baseline ? "Baseline" : review.engine);
  put("diagnosis", baseline ? "Record the healthy path" : stage === "Recovery" ? "DNS and TLS recovered" : review.title);
  put("reason", baseline ? "Compare the hostname with the private endpoint. Keep public access off throughout the exercise." :
    stage === "Recovery" ? "The latest checks match the baseline. The incident records remain available for your review." : review.detail);
  if (verified) for (const id of review.citations) get("citations").append(cite(id));
  if (baseline) get("citations").append(cite("MON-01"));
  put("uncertainty", baseline ? "Next, remove only the VNet link. Confirm that no other resource changes." :
    stage === "Recovery" ? "Check for configuration drift and clean up your lab. A successful TLS check does not grant data access." : review.uncertainty);
  if (!incidentNow || !verified) put("review", "View connection checks →");
  const listRecords = (target, filter) => {
    const list = get(target);
    list.replaceChildren();
    for (const item of records) {
      if (filter && item.source !== filter) continue;
      const btn = make("button", undefined, "row");
      const label = make("span", item.source, "src");
      label.dataset.kind = item.id.split("-")[0];
      btn.append(make("time", item.time.slice(11,16)), label, make("strong", item.summary),
        make("span", item.id, "tag"), make("span", "›", "tail"));
      btn.onclick = () => source(item.id);
      list.append(btn);
    }
  };
  for (const name of ["All records", ...new Set(records.map(r => r.source))]) {
    const btn = make("button", name);
    btn.setAttribute("aria-pressed", String(name === "All records"));
    btn.onclick = () => {
      for (const peer of get("filters").children) peer.setAttribute("aria-pressed", String(peer === btn));
      listRecords("records", name === "All records" ? null : name);
    };
    get("filters").append(btn);
  }
  listRecords("timeline");
  listRecords("records");
  if (verified) {
    for (const claim of review.claims) {
      const row = make("div", undefined, "claim");
      row.append(make("span", claim.text), ...claim.ids.map(cite));
      get("claims").append(row);
    }
    get("claims").append(make("p", "Compare each claim with the source. A valid ID alone cannot prove a conclusion."));
  } else put("claims", baseline ? "No incident yet. Capture the failure before diagnosing it." : "A repair was withheld. Check the original records.");
  const suggested = verified && incidentNow;
  put("repairTitle", baseline ? "Before injecting the fault" : stage === "Recovery" ? "Finish the lab" :
    suggested ? "Restore the private DNS link" : "Review withheld");
  put("repairExplanation", baseline ? "Compare the following baseline with the fault. The private endpoint must stay approved." :
    stage === "Recovery" ? "Review a final plan using the healthy variables. Check for zero changes before teardown." :
    !suggested ? "There is no validated proposal. Do not apply a change." :
    "Expected change only. Confirm the exact Terraform diff in your terminal. Stop if anything else changes.");
  if (suggested) {
    const resource = simulated ? "terraform_data.zone_link" : "azurerm_private_dns_zone_virtual_network_link.blob";
    put("diff", "+ " + resource + '["blob"]\n1 to add · 0 to change · 0 to destroy');
  }
  if (reviewable || (baseline && mode !== "demo")) {
    const file = baseline ? "fault" : "healthy";
    const command = "terraform -chdir=" + mode + " plan -var-file=../environments/" + file + ".tfvars";
    get("steps").append(make("pre", command));
    const steps = make("ol");
    const tasks = baseline ? ["Review one deletion, the VNet link only.", "If correct, run interactive apply with the same variables. Capture Incident."] :
      ["Compare the citations with the affected VNet and DNS zone. The synthetic case cannot prove your live configuration.",
       "Choose whether to proceed. Run interactive apply with the same variables only after reviewing the plan. Type no to reject it.",
       "After approval, capture Recovery and confirm private DNS, TLS and public access controls. Check the final plan for zero changes."];
    for (const item of tasks) steps.append(make("li", item));
    get("steps").append(steps);
  }
  if (mode === "demo") get("steps").append(make("p", "Preview only. Start the offline Terraform exercise to practice approval."));
  put("checkLabel", simulated ? "SIMULATED" : "VM + AZURE CONTROL PLANE");
  for (const name of ["Baseline","Incident","Recovery"]) {
    const observation = run.checks[name];
    const panel = make("div", undefined, "check " + name.toLowerCase());
    panel.append(make("b", name));
    if (observation) {
      panel.append(make("p", "DNS · " + (observation.answer || "No IPv4 answer")), make("p", "TLS · " + observation.tls),
        make("p", "Public access · " + (observation.publicAccess ? "enabled" : "disabled")),
        make("small", observation.observed));
    } else panel.append(make("p", "Not captured"));
    get("checks").append(panel);
  }
  put("resultNote", "Target · " + measurement.expected + " with verified TLS on 443 and public access disabled. " +
    (simulated ? "These are simulated outcomes, not live Azure results." : "The evidence timeline is fictional. Only these timestamped observations come from your lab."));
  put("revision", "Run " + run.id + "  /  Revision " + run.revision + "  /  " + created);
})();
