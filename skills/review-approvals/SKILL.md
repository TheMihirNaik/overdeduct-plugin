---
name: review-approvals
description: Use when a managed-recovery client wants to go through the disputes OverDeduct asks them to approve.
---

# Review disputes to approve

Show the requests from `my_approvals`. For each, a short table: deduction, amount, why OverDeduct recommends disputing, expected back. Then ask what to approve or decline. Only call `decide_disputes` once the person has said exactly what to do.
