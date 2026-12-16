#!/usr/bin/env ruby
require "json"

abort "usage: merge <catalog> <locale> <draft.json>" unless ARGV.length == 3
catalog_path, locale, draft_path = ARGV
catalog = JSON.parse(File.read(catalog_path))
keys = catalog.fetch("strings").keys.sort
translations = JSON.parse(File.read(draft_path))
abort "expected #{keys.length} translations, got #{translations.length}" unless translations.length == keys.length

placeholder = /%(?:%|(?:\d+\$)?[-+0#]*(?:\d+|\*)?(?:\.\d+)?(?:hh|h|ll|l|q|L|z|t|j)?[@dDuUxXoOfFeEgGaAcCsSp])/
keys.zip(translations).each do |key, translation|
  abort "placeholder mismatch for #{key.inspect}" unless key.scan(placeholder).sort == translation.scan(placeholder).sort
  catalog["strings"][key]["localizations"] ||= {}
  catalog["strings"][key]["localizations"][locale] = {
    "stringUnit" => { "state" => "translated", "value" => translation }
  }
end

File.write(catalog_path, JSON.pretty_generate(catalog) + "\n")
