# Ändringslogg

## 2.2.4 – enklare resöversikt – 2026-11-29

- Reseförslag visar total restid inklusive gång och väntan i stället för gångavstånd.
- Väntesteg visar bara väntetid. Gångsteg visar avstånd och mål; linjesteg behåller avgångstid och hållplatser.
- Gånglänkar mellan två linjer på samma hållplats visas som Byte / Samma hållplats utan meter. Identifiering använder hållplatsområdets GID, annars exakt fullständigt namn. Tidslinjen och dess tider bevaras.

## 2.2.3 – reseplanerare och tydligare avgångstider – 2026-11-29

- Åk hem heter nu Reseplanerare. Ändra har separata Till/Från-val med tre verifierade destinationshållplatser. Privat hemadress är standard vid varje öppning; andra val skriver inte över den.
- Toltorpsskolan är borttagen från förvalda startplatser i reseplaneraren. Hem-profilens avgångar behålls.
- Hem och Jobb visar avgångsklockslag på en egen diskret rad: Ber. HH:mm eller Tidtabell HH:mm.
- Försening visas som N min sen på samma rad och försvinner inte vid ändrat hållplatsläge. Blå minuter inkluderar redan förseningen.
- Gammal data och inställda avgångar får ingen missvisande beräknad tid.

## 2.2.2 – tydlig destination och automatisk start – 2026-11-29

- Sparad hemdestination visas under Åk hem och över reseförslagen.
- Automatisk position med synlig GPS-sökning, tidräknare och aktivitet. Närmaste hållplats ger ett begripligt namn åt startplatsen.
- Hemadress väljs genom adressökning; manuell koordinatinmatning är borttagen. Privata inställningar behåller destinationen utanför Git och appfilen.
- Alternativa starthållplatser finns under Ändra. Direktanslutningen utan egen server behålls.

## 2.2.1 – rättad touchhantering – 2026-11-29

- Åk hem och resevyn tar nu emot tryckets koordinater. BehaviorDelegate.onSelect returnerar false så att Garmin anropar onTap; fysisk Enter hanteras separat i onKey. Tidigare tog profilbyte respektive uppdatering hand om alla tryck.
- Anpassad knappfont så att Hållplats och Åk hem ryms på den runda skärmen.
- Regressionstest för Garmins ordning behavior → input, båda knappområdena och fysisk Enter. Verkliga simulatortryck öppnade Åk hem och dess Start-meny.

## 2.2.0 – Åk hem utan server – 2026-11-28

- Integrerar resevy och tidslinje från v2.2-ak-hem (191bdc7) i den befintliga direktanslutna appen. Befintligt app-ID, Glance, avgångsfilter och privata API-inställningar behålls.
- Direkt resesökning via APR v4, GPS med timeout, manuellt hållplatsval och hållplatssökning. Privata hemkoordinater kan anges i klockans Start-meny.
- Tidslinje, gång/byten/väntan, följläge och återgång till resealternativen. Inga positioner eller resplaner sparas i beständig trafikcache.
- SDK-fel, textöverlappning, försenade callbacks och omöjliga realtidsanslutningar åtgärdade. Stora svar ger tydligt fel eller markerad begränsad lista.
- Verifieringsresultat och kvarstående fysisk acceptans dokumenteras i docs/v2.2-ak-hem.md.

## 2.1.0 – implementation under verifiering – 2026-11-28

- Implementerad privat Node-backend för Planera Resa v4 med schema, generiska filter, OAuth, cache, tidsgränser och rate limit.
- Implementerad Monkey C-app för Venu 4 med Glance A, fullvy, cache och profilbyte.
- 29 Node-tester passerar; generell app- och native testkompilering passerar.
- Ny kontoguide, lokal inmatning av hemligheter, byggscript och separata live-kontroller.
- Inte en driftklar release: credentials, verifierade GID:n/riktningar, device packages, simulator, HTTPS-drift och klocktest återstår.
