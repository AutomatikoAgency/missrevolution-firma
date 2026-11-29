# DocuSeal per Miss Revolution

Modifiche del 29 novembre 2026, a cura di AutomatikoAgency, a partire da DocuSeal 3.4.0.

- Pagine e mail del firmatario con il marchio Miss Revolution, lingua italiana e collegamento al sorgente.
- Pannello del firmatario con firma a mano e opzione di firma scritta su computer.
- Secondo giro: layout e accessibilità del firmatario, esito della richiesta di copia e link firmato nella mail di completamento.
- Build per tag in GitHub Actions e verifica del perimetro rispetto al tag upstream.

Il diff contro `3.4.0` elenca i file modificati. Firma, audit trail, PDF, webhook e API usano il codice originale. Nel job di completamento cambiano solo i parametri della mail di copia.

Il software resta soggetto a [AGPL-3.0](LICENSE) e ai [termini aggiuntivi](LICENSE_ADDITIONAL_TERMS).
Il carattere Manrope è distribuito con la [SIL Open Font License 1.1](public/brand/fonts/OFL.txt).
Il logo Miss Revolution è un marchio di terzi ed è escluso dalla licenza del software.

Per costruire l'immagine dal sorgente, scrivere `3.4.0` in `.version` e il tag del fork in
`config/missrevolution_source_ref`. Eseguire `script/verifica-perimetro.sh 3.4.0` e
`docker build --platform linux/amd64 -t missrevolution-firma .` dalla radice del repository.
