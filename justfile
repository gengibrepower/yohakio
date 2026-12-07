set shell := ["bash", "-euo", "pipefail", "-c"]

default:
    @just --list

check: check-hooks

# testes do hook que lê o docs/dominio.json (ADR 0002)
check-hooks:
    node --test .claude/hooks/dominio.test.mjs
