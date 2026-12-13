# Clef 2 on Apple Silicon

The built-in Clef plugin recognizes the joint head and runs the Qwen4 MoE
backbone in the MLX engine. It uses the final mixed hidden rows and the output
projection for each option. No Python process is needed during inference.

## Pack layout

Create a separate model root containing `Cloudflare/clef-2/`. Use these files
together in that directory:

- The Clef 2 backbone converted with mlx-vlm 0.8.4 (8-bit affine, group 64):
  `config.json`, `model.safetensors.index.json`, and the indexed shards.
- `joint_head_config.json` and `joint_head.safetensors` from
  [Cloudflare/clef-2](https://huggingface.co/Cloudflare/clef-2/tree/0fe0dd34811ce7402715d7f37ea48ae3147394df).
  Keep the head outside the backbone index.
- A compatible Qwen4-35B-A3B `tokenizer.json` and `tokenizer_config.json`.
  The official release's standalone `tiktoken.model` is insufficient for this loader.

Use the actual Clef 2 weights. A Qwen4 chat checkpoint with the same dimensions
does not establish parity. Only the text/JSON path was validated for Clef 2.

## Local verification

From a ReleaseFast build, run an isolated instance with a model root containing
only the pack above. Replace the example root if necessary.

```sh
zig-out/bin/mlx-serve serve --host 127.0.0.1 --port 11239 --no-plugins \
  --model-dir "$HOME/.lllm/clef2/native"
```

In another shell, run `ruby tests/test_clef2.rb 11239`. It checks discovery,
`POST /v1/decisions`, the `/v1/systemone` alias, reference answers, usage, and
unload. The test unloads the model even if a comparison fails.
