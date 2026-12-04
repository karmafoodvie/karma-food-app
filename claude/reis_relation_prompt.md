# Prompt: Reis-Relation (Umrechnungstabelle Hauptgerichte → Reis)

Du arbeitest an der Karma Food App (`public/index.html`, siehe CLAUDE.md). Aufgabe: Der Reis im Forecast (Organisation → Filiale → Wochentabelle) soll sich automatisch an die Mengen der Hauptgerichte anpassen.

## Regeln
- Hauptgerichte = alle Kategorien außer `KF_REL_OHNE` (Reis, Salat, Lasagne, Samosas, Meatballs = Stück, MixPortion). Mengen in Behältern.
- Faktor = Reis ÷ Summe Hauptgerichte, **je Filiale** gelernt (`kfReisFaktor`): Start 0,5; Termin mit Ergebnis (Entsorgung erfasst) → ausverkauft: Faktor ↑ (Ziel Relation × 1,15); Entsorgung > 2: ↓ (× 0,92, > 6: × 0,85); sonst Richtung beobachtete Relation. Gewicht neuer Termin 25 %, Grenzen 0,3–0,75, unter 4 Terminen Standard 0,5.
- Ändert Organisation/Filiale Dal, Curry, Biryani, Chili, Tofu … (`updateForecastQtyOrg`), ruft die App `kfReisFolgt` auf: Reis = Faktor × Summe, auf 0,25 gerundet, mind. 0,25. Das passiert nur, wenn der Reis leer ist oder noch dem letzten Vorschlag entspricht. Manuell gesetzter Reis bleibt, nur Vorschlag und Hinweis ändern sich.
- Automatisch gesetzter Reis wird als `angepasst` mit Grund „Reis folgt Hauptgerichten (automatisch)“ gespeichert (nicht als „bestätigt“, damit das Lernen nicht verfälscht wird).
- Unter der Tabelle steht der gelernte Faktor je Filiale.

## Weiterentwicklung (wöchentlich prüfen)
1. Mit `forecast_qty` + `disposal` (Reis, `sold_out_time`, `leftover_qty`) je Filiale und Wochentag prüfen, ob ein eigener Faktor pro Wochentag oder pro Gericht-Mix (Biryani vs. Dal vs. Curry) bessere Treffer bringt. Mixed Combos (Biryani mit mehr/weniger Reis, Dal mit Reis) einzeln auswerten.
2. Umsatz/Verkäufe aus Karma Finance (`pos_meal_daily`, `pos_order_daily`) gegenprüfen.
3. Einheit von `leftover_qty` (Portionen vs. Behälter) klären, bevor die Schwellen (2 / 6) geändert werden.
4. Bericht mit Befund und Vorschlag für neue Faktoren; Änderungen am Code nur nach Freigabe, APP_VERSION erhöhen, Syntax prüfen.
