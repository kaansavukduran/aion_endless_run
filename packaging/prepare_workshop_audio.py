"""Rebuild the workshop cue with the shared Mission 1 instruments."""
from compose_arcade_score import SCORES, kit, render

if __name__ == "__main__":
    render("workshop", SCORES["workshop"], kit())
