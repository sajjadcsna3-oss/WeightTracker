#!/usr/bin/env ruby

require "json"
require "net/http"
require "uri"

abort "usage: google_translate_catalog.rb <catalog>" unless ARGV.length == 1

catalog_path = ARGV.fetch(0)
catalog = JSON.parse(File.read(catalog_path))
strings = catalog.fetch("strings")
source_language = catalog.fetch("sourceLanguage")

locales = {
  "ar" => "ar", "bn" => "bn", "ur" => "ur", "fr" => "fr", "es" => "es",
  "de" => "de", "zh-Hans" => "zh-CN", "zh-Hant" => "zh-TW", "ja" => "ja",
  "ko" => "ko", "hi" => "hi", "pt-BR" => "pt", "it" => "it", "ru" => "ru",
  "tr" => "tr", "id" => "id", "ms" => "ms", "vi" => "vi", "th" => "th",
  "nl" => "nl", "pl" => "pl", "uk" => "uk", "fa" => "fa", "pa" => "pa",
  "ta" => "ta", "te" => "te", "mr" => "mr", "gu" => "gu", "el" => "el",
  "sv" => "sv", "da" => "da", "nb" => "no", "fi" => "fi", "cs" => "cs"
}.freeze

placeholder_pattern = /%(?:%|(?:\d+\$)?[-+0#]*(?:\d+|\*)?(?:\.\d+)?(?:hh|h|ll|l|q|L|z|t|j)?[@dDuUxXoOfFeEgGaAcCsSp])/
protected_terms = [
  "Weight Tracker Pro", "Weight Tracker", "Meal Lens", "Apple Health", "Touch ID",
  "Core ML", "CSV", "BMI", "kcal", "kg", "lb", "cm", "ft/in"
].freeze

def protect(value, placeholder_pattern, protected_terms)
  replacements = []
  result = value.gsub(placeholder_pattern) do |match|
    token = "__WTP#{replacements.length}__"
    replacements << [token, match]
    token
  end
  protected_terms.each do |term|
    result = result.gsub(term) do
      token = "__WTT#{replacements.length}__"
      replacements << [token, term]
      token
    end
  end
  [result, replacements]
end

def restore(value, replacements)
  replacements.reduce(value) { |result, (token, original)| result.gsub(token, original) }
end

def translate_batch(items, target)
  payload = items.each_with_index.map { |item, index| "__WT#{format('%04d', index)}__ #{item.fetch(:protected)}" }.join("\n")
  uri = URI("https://translate.googleapis.com/translate_a/single")
  uri.query = URI.encode_www_form(client: "gtx", sl: "en", tl: target, dt: "t", q: payload)

  response = Net::HTTP.get_response(uri)
  raise "translation request failed: HTTP #{response.code}" unless response.is_a?(Net::HTTPSuccess)

  translated = JSON.parse(response.body).fetch(0).map { |chunk| chunk.fetch(0) }.join
  matches = translated.scan(/__WT(\d{4})__\s*(.*?)(?=\n?__WT\d{4}__|\z)/m)
  result = matches.to_h { |index, value| [index.to_i, value.strip] }
  raise "expected #{items.length} translations, got #{result.length}" unless result.length == items.length

  items.each_index.map { |index| result.fetch(index) }
end

locales.each do |locale, target|
  missing = strings.keys.sort.map do |key|
    next if strings.fetch(key).dig("localizations", locale, "stringUnit", "value")
    protected, replacements = protect(key, placeholder_pattern, protected_terms)
    { key: key, protected: protected, replacements: replacements }
  end.compact
  next if missing.empty?

  batches = []
  current = []
  current_size = 0
  missing.each do |item|
    item_size = item.fetch(:protected).bytesize + 16
    if !current.empty? && current_size + item_size > 3_500
      batches << current
      current = []
      current_size = 0
    end
    current << item
    current_size += item_size
  end
  batches << current unless current.empty?

  completed = 0
  batches.each do |batch|
    translations = nil
    4.times do |attempt|
      begin
        translations = translate_batch(batch, target)
        break
      rescue StandardError => error
        warn "#{locale}: batch retry #{attempt + 1}: #{error.message}"
        sleep(2**attempt)
      end
    end
    raise "#{locale}: translation batch failed" unless translations

    batch.zip(translations).each do |item, translated|
      key = item.fetch(:key)
      required_tokens = item.fetch(:replacements).map(&:first)
      unless required_tokens.all? { |token| translated.include?(token) }
        warn "#{locale}: retrying protected string #{key.inspect} individually"
        translated = translate_batch([item], target).fetch(0)
      end
      restored = restore(translated, item.fetch(:replacements))
      unless key.scan(placeholder_pattern).sort == restored.scan(placeholder_pattern).sort
        warn "#{locale}: preserving source after placeholder mismatch for #{key.inspect}"
        restored = key
      end
      strings.fetch(key)["localizations"] ||= {}
      strings.fetch(key).fetch("localizations")[locale] = {
        "stringUnit" => { "state" => "translated", "value" => restored }
      }
    end
    completed += batch.length
    warn "#{locale}: #{completed}/#{missing.length}"
  end
end

# Short strings made mostly of placeholders can be returned without their
# surrounding words by machine translation. Keep reviewed, natural overrides
# for those known cases.
overrides = {
  "bn" => { "on %@" => "%@ তারিখে" },
  "ur" => { "on %@" => "%@ کو" },
  "tr" => { "on %@" => "%@ tarihinde" },
  "vi" => { "%lld%% of the way" => "đã hoàn thành %lld%%" },
  "pa" => { "Healthy range for %@" => "%@ ਲਈ ਸਿਹਤਮੰਦ ਸੀਮਾ", "on %@" => "%@ ਨੂੰ" },
  "mr" => { "Healthy range for %@" => "%@ साठी आरोग्यदायी श्रेणी", "on %@" => "%@ रोजी" },
  "gu" => { "Healthy range for %@" => "%@ માટે તંદુરસ્ત શ્રેણી", "on %@" => "%@ ના રોજ" },
  "id" => { "Series" => "Seri" },
  "uk" => { "Series" => "Серія" },
  "fa" => { "Series" => "سری" },
  "el" => { "Series" => "Σειρά" },
  "cs" => { "PROFILE" => "PROFIL", "Series" => "Řada" }
}.freeze

overrides.each do |locale, values|
  values.each do |key, value|
    strings.fetch(key).fetch("localizations").fetch(locale).fetch("stringUnit")["value"] = value
  end
end

File.write(catalog_path, JSON.pretty_generate(catalog) + "\n")
warn "Completed all missing localizations (source: #{source_language})."
