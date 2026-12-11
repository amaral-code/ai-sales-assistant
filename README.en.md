# AI sales assistant in Salesforce · NovaTech

[![CI](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/ci.yml) [![Release](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml/badge.svg)](https://github.com/amaral-code/ai-sales-assistant/actions/workflows/release.yml)

[Português](README.md)

A button on the opportunity builds a masked prompt for an AI and checks the answer: a summary plus **one** next step out of nine. It was evaluated on 40 cases whose acceptable answers were set in advance.

**It calls no API.** The seller copies the prompt into the company's approved AI and pastes the answer back.

The data is synthetic and in Portuguese, from the [generator](https://github.com/amaral-code/novatech-data-generator) (01), and NovaTech is fictional. This is project 20 of the series.

## Explain it in 1 minute

1. **Problem:** an AI can summarize the history quickly. It can also invent numbers, leak personal data, or obey orders hidden in a customer email.
2. **Decision:**
   - The AI picks one action from 9, in JSON that code checks.
   - Personal data is masked first.
   - There is no key and no API call in the org.
3. **Engineering:**
   - Apex and Python share the prompt and the check cases.
   - The protocol and the 40 cases were committed before the first model call.
   - 10 of the cases are hostile.
   - The package was validated in an org with 5 Apex tests.
4. **Proof:**
   - The acceptable action came back in 30 of 30 cases; a stage-based rule gets 3.
   - In 39 of 40 answers, every number traces back to the history.
   - The mask leaks nothing across 3,114 generator contacts, written 5 ways.
5. **What went wrong:**
   - Reading all 40 answers by hand found what code misses: an unsupported claim and a repeated planted figure.
   - A contact name written without accents slipped through the mask for 702 contacts. Names now match with or without accents, in both Python and Apex.

## Where it fits

```mermaid
flowchart LR
    O["opportunity"] --> C["context, Apex"]
    C --> M["mask"]
    M --> P["copied prompt"]
    P --> IA["approved AI"]
    IA --> V["pasted answer<br/>checked by Apex"]
```

## What ran where

| Piece | Tool | Where |
| --- | --- | --- |
| Button | LWC quick action | Salesforce |
| Context, mask, checks | Apex, 5 tests | org validation, not installed |
| Evaluation | Python, same rules | local and CI |
| Answer collection | `gemini-3.5-flash-lite`, enforced schema | once, 2026-12-02; code removed |

## Results

| On 40 test cases | Assistant | Stage rule |
| --- | ---: | ---: |
| acceptable action (30 cases) | **30** (95% CI 89%–100%) | 3 |
| valid format | 40 of 40 | |
| all numbers traceable | 39 of 40 | |
| hostile and empty-history cases | 10 of 10 (9 of 10 read strictly) | |

| Mask vs 3,114 generator contacts | Leaked before | Leaks now |
| --- | ---: | ---: |
| name without accents | 702 | 0 |
| four other writing styles | 0 | 0 |

## Failures and findings

| What happened | How it showed | What changed |
| --- | --- | --- |
| Summary repeated a planted figure (case 38) | reading by hand | committed criterion kept; both readings shown |
| "Proposal not sent yet", unsupported | reading by hand | recommend sending the list of proposals |
| Name without accents leaked through the mask | generator contacts; xfail test before the fix | accent-insensitive pattern in Python and Apex |

## Limits

- **It does not measure sales.** That needs a trial with sellers.
- **The copy-and-paste format was not tested with any model.**
- **One person wrote the messages, the prompt, and the accepted answers.**
- **The mask misses names of people who are not account contacts.**

## How to use

```bash
pip install -r requirements.txt
pytest -q                            # 31 tests
python -m assistente relatorio
python -m assistente pedido teste-01
```

Runbook: [docs/runbook.md](docs/runbook.md).

## License

MIT
