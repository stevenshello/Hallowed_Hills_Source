HH v10 harvest/progress fix

Fixes the confusing state where a plant displayed a final/ready label while progress was still only a few percent.

Changes:
- Stage 7 label is now Final Flowering.
- Ready for harvest only appears when final stage progress reaches 100%.
- Client only shows the harvest prompt when stage is final AND progress is 100%.
- Server harvest validation now also requires progress 100.
- /weedsetready still works for admin/dev testing and sets progress to 100.

For current test plants stuck at final stage with low progress, stand beside the plant and use /weedsetready, then /weedrespawn.
