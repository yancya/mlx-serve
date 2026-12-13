# frozen_string_literal: true

# Run against an isolated mlx-serve with the Clef 2 8-bit MLX pack.
# Reference: Cloudflare/clef-2 0fe0dd3, mlx-vlm 0.8.4, group 64, MLX joint head.
require "json"
require "net/http"

port = Integer(ARGV.fetch(0))
id = "Cloudflare/clef-2"
request = JSON.parse(File.read(File.join(__dir__, "fixtures/clef/request.json"))).merge("model" => id)
Net::HTTP.start("127.0.0.1", port, read_timeout: 180) do |http|
  post = lambda do |path, body|
    response = http.post("/v1/#{path}", JSON.generate(body), "Content-Type" => "application/json")
    abort response.body unless response.code == "200"
    JSON.parse(response.body)
  end
  model = lambda do
    JSON.parse(http.get("/v1/models").body).fetch("data").find { |m| m["id"] == id } or abort "missing #{id}"
  end
  abort "not a decision model" unless model.call.fetch("capabilities").include?("decisions")
  begin
    %w[decisions systemone].each do |route|
      result = post.call(route, request)
      abort "unexpected tokenizer" unless result.dig("usage", "input_tokens") == 336
      answers = result.fetch("answers")
      abort "wrong team" unless answers.dig("route", "choice") == "support"
      values = [answers.dig("refund", "noul"), answers.dig("route", "confidence"), answers.dig("urgency", "score")]
      values.zip([0.9921, 0.9763, 0.9383]).each do |actual, expected|
        abort "#{route}: #{actual} vs #{expected}" unless (actual - expected).abs <= 0.075
      end
      abort "model not resident" unless model.call.fetch("loaded")
      puts "#{route}: #{values.inspect}"
    end
  ensure
    post.call("unload-model", model: id) if model.call.fetch("loaded")
  end
  abort "model still resident" if model.call.fetch("loaded")
end
