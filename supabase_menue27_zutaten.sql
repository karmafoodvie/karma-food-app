-- Menü 27 (ab Mo 04.01.2027): Zutaten/Allergene für Gerichte, die nur ANDERS BENANNT sind als in der bisherigen Karte.
-- Wird NICHT automatisch ausgeführt — erst nach Freigabe durch Tini. Nur INSERT, überschreibt nichts (NOT EXISTS),
-- rein additiv und jederzeit rückgängig zu machen:  delete from allergene_rezepturen where verantwortlich='menue27-uebernahme';
-- Die Zeilen kommen OHNE zkey und mit crew_bestaetigt=false: Die App findet sie über den Gerichtsnamen, die Küche
-- prüft sie und bestätigt/speichert sie beim ersten Mal (dabei bekommt die Zeile ihren "m27_"-Schlüssel).
-- Bewusst NICHT kopiert (Zusammensetzung ändert sich, Küche muss neu erfassen): Vegetarisches Butter Gemüse Curry (echte
-- Butter → Milch G), Protein Power Chili mit Quinoa (ggf. ohne Sojahack → F), Toor Dal mit Sambar / South Indian Dal (ohne
-- Kürbis), Cremiges Green Palak Curry mit Kichererbsen (+ Kichererbsen), Shahi Paneer Veggie Curry bleibt kopiert (G, H).
insert into allergene_rezepturen (gericht, zutaten, allergene_codes, crew_bestaetigt, aktualisiert_am, verantwortlich)
select m.neu, r.zutaten, r.allergene_codes, false, now(), 'menue27-uebernahme'
from (values
  ('Karotten Quinoa Bowl mit Zitronen Hummus Dip','Karotten Quinoa Bowl mit Zitronen Hummus'),
  ('Shahi Paneer Veggie Curry','Shahi Paneer Curry'),
  ('Tofu Mango Coconut Veggie Curry','Coconut Mango Tofu Curry'),
  ('Gelbes Thai Veggie Curry','Gelbes Thai Curry'),
  ('Veggie (M)eatballs mit Parmesan','Veggie (M)eatballs und Parmesan'),
  ('White Bean Pesto Lasagne','White Bean Pesto Veggie Lasagne'),
  ('Kaffir Lime Kokos Biryani mit Raita','Kaffir Lime Kokos Biryani'),
  ('Fruchtiges Chana Veggie Curry','Fruchtiges Chana Curry'),
  ('Smoky Biryani mit Kidneybohnen & Raita','Smoky Veggie Biryani & mit Kidneybohnen & Raita'),
  ('Dal mit Punjabi Gewürz Tadka','Dal mit Gewürz Tadka'),
  ('Dal Tadka mit roten Linsen','Dal Tadka')
) m(neu, alt)
join lateral (
  select zutaten, allergene_codes from allergene_rezepturen x
  where x.gericht = m.alt and coalesce(x.zutaten,'') <> ''
  order by x.aktualisiert_am desc nulls last limit 1
) r on true
where not exists (select 1 from allergene_rezepturen y where y.gericht = m.neu);
