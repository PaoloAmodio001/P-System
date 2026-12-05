# Piano: sicurezza bizantina con certificati di quorum

## Liveness, consegna e governo, branch `release-unica`, 2026-12-05

**Modifiche.** Due moduli nuovi, nessun enunciato esistente cambiato, 320 teoremi in 31 moduli.

- `QuorumDelivery.lean`: `honest_sender_executes_everywhere` porta la liveness dalla richiesta all'esecuzione su ogni nodo onesto (`CONDITIONAL`: consegna, onestà del mittente, id distinti). `executes_when_delivered_ready`: un certificato consegnato quando l'evento può girare viene eseguito; una consegna ripetuta è un nuovo tentativo. `noConflict_of_honest_sender` e `old_keys_no_double_spend_signed` tolgono `NoConflict` e `SingleVersion` come ipotesi sulla rete e su tutti i lock: restano come onestà del solo mittente interessato. Per i lock la firma del mittente è controllata in Python da `EpochReport.verify` (`core/attestation.py`), verificato nel codice. `liveness_hypotheses_hold`: un'esecuzione con quattro validatori, uno guasto, in cui tutte le ipotesi valgono.
- `QuorumGovernance.lean`: `two_orders_block_exact` (un governo che firma due ordini può bloccare la catena delle epoche se e solo se `n + 1 < 2q`; quindi per ogni comitato standard, `two_orders_can_block_every_f`) e `two_orders_pass_exact` (due comitati per un'epoca se e solo se `2q ≤ n + k`: il limite di `order_unique` è esatto). `two_orders_can_block` valeva solo per `n = 4`.

**Punti richiesti da Paolo (1-5).** 4 chiuso (`two_orders_block_exact`). 5: la fiducia nel governo è ora delimitata esattamente: con l'equivocazione può solo bloccare, mai biforcare; biforca solo nominando un comitato fuori dal limite (`quorum_bound_complete`); questo resta un'ipotesi di fiducia. 3: liveness da un capo all'altro, condizionata alla consegna; una liveness incondizionata è impossibile in rete asincrona. 2: `SingleVersion` e `NoConflict` ridotte all'onestà del mittente; la consegna resta ipotesi per lo stesso motivo del punto 3. 1: il legame Python-Lean resta `EMPIRICAL` (differenziali A-E): Lean non ha una semantica di Python, e renderlo `FORMAL` richiederebbe di scrivere il nodo in Lean ed eseguire quel codice, una decisione architetturale.

**Verifiche.** `lake build` e `tests/lean`, controllo degli assiomi (320 teoremi, solo gli assiomi standard).

**Aperto.** Il punto 1 come sopra. La complessità di `_execution_order`.

**Test instabile, corretto.** La CI del `main` dopo il merge della PR #4 (`8049c4a`) è fallita su `test_a_restored_backup_votes_for_nothing_until_the_next_epoch`, con lo stesso albero passato nella PR: il nodo 1 rimanda da solo la richiesta di `third`, che può diventare finale prima del reinvio del test; il nonce è allora superato e l'API risponde 409. Riprodotto forzando l'ordine (409 identico); il test ora accetta il 409 e richiede comunque che l'evento diventi finale. Nessuna modifica al prodotto.

## Testimoni generali e pubblicazione su P-System2, branch `release-unica`, 2026-12-04

**Modifiche.** In `QuorumTightness.lean`: `fork_with_one_forged_signature` (per ogni `f ≥ 1`, una sola firma falsificata di un onesto basta a far biforcare due nodi onesti, e l'esecuzione viola `Unforgeable`) e `fork_with_faulty_receiver_every_f` (per ogni `f ≥ 1`, con `Unforgeable` vera un nodo guasto esegue una versione in conflitto con un onesto). Tutti i testimoni di `QuorumNonVacuity` sulle biforcazioni hanno ora una versione per ogni `f`. 302 teoremi.

**Pubblicazione.** Il lavoro precedente è su `main` di P-System (PR #11, `58aea63`, lasciato su decisione di Paolo) e di P-System2 (PR #2, `9e7a1eb`). Il repository di destinazione per "pubblica" è P-System2.

**Non pubblicati, di proposito.** `core/derive_explain.md` e `core/derive_review.md`: note generate a macchina, non verificate (la seconda dichiara un DoS critico in `core/derive.py` senza misure). `.serena/` e `CLAUDE.local.md`: configurazione privata.

**Aperto.** `two_orders_can_block` resta per `n = 4`. Le ipotesi `SingleVersion` e di consegna. Verificare con una misura l'affermazione sulla complessità di `_execution_order`.

## Limite del quorum completo ed etichette corrette, branch `release-unica`, 2026-12-04

**Modifiche.** `QuorumTightness.lean` ora copre anche `k ≥ q`: `quorum_bound_complete` dice che, per ogni `n`, `q` e `k`, ogni esecuzione con `k` nodi guasti distinti è sicura se e solo se `n + k < 2q` oppure al più un validatore è onesto (`n < k + 2`). Nuovi `fork_with_faulty_quorum` (i guasti firmano da soli due versioni) e `run_same_key`, `one_node_one_version` (un solo nodo onesto non esegue mai due versioni: è il controllo del nonce, non un risultato fra più nodi). Tre teoremi dichiarati `FORMAL` erano per definizione `TRIVIAL` (la prova srotola una definizione) e sono stati rietichettati in `docs/PROOF-OBLIGATIONS.md`: `apply_elsewhere`, `old_certificate_outside_locks_refused`, `two_versions_in_locks_both_accepted`; nel README la riga sulle chiavi dei comitati terminati cita ora `accepted_complete`. Nessun enunciato esistente cambiato.

**Verifiche.** `lake build` e `tests/lean`, controllo degli assiomi (296 teoremi, solo gli assiomi standard), `tests/test_documents.py`, hook di pre-commit (2266 test).

**Aperto.** Il punto del limite `k ≥ q` è chiuso. Restano le ipotesi `SingleVersion` e di consegna, e i testimoni ancora solo per `n = 4` (`fork_with_forged_signature`, `fork_with_faulty_receiver`, `two_orders_can_block`).

## Limite esatto del quorum e scadenze nei test, branch `release-unica`, 2026-12-04

Commit `7b03186` e `bdeedca`. **Verifiche:** la suite completa (3180 superati, 1 xfail) e i differenziali a 15 seed dei quattro file della CI (62 superati, nessuna divergenza da Lean) sono stati eseguiti su `b5c2c72`, prima di queste modifiche. Dopo le modifiche: i file toccati, i loro mutazionali, `tests/test_documents.py`, l'hook di pre-commit (`pytest -m "not slow"`, 2266 test, e le due `lake build`), il controllo degli assiomi (292 teoremi, solo `propext`, `Quot.sound`, `Classical.choice`).

**Modifiche.** `lean-math/QuorumTightness.lean`, 16 teoremi, nessun enunciato esistente cambiato: `quorum_bound_exact` (con `k < q` nodi guasti, ogni esecuzione è sicura se e solo se `n + k < 2q`), `fork_without_quorum_intersection` (se `2q ≤ n + k`, un'esecuzione senza firme falsificate in cui due nodi onesti eseguono due versioni di una spesa), `fork_with_quorum_2f` e `fork_with_f_plus_one_faults` per ogni `f ≥ 1`, che prima valevano solo per `n = 4`. `tests/deadline.py`: cinque mutazioni erano rilevate solo dal limite di 120 s del runner; ora le chiamate che bloccano hanno una scadenza di 10-20 s e le mutazioni sono rilevate in 17-40 s. Corretta una corsa in `test_one_address_does_not_push_out_another` (sotto carico falliva 11 volte su 24, dopo 0 su 24). Documenti: tolte da `docs/PROOF-OBLIGATIONS.md` due frasi non più vere (`QuorumReplica` non usato da nessun nodo, nessun differenziale per epoche e soglie); conteggi 276/28 portati a 292/29.

**Problemi.** La regola di `CLAUDE.local.md` puntava a `docs/piano-bizantino.md`, spostato qui: aggiornata su indicazione di Paolo.

**Aperto.** Il caso `k ≥ q` del limite del quorum. L'ipotesi `SingleVersion` sulle chiavi dei comitati terminati e l'ipotesi di consegna di `honest_sender_certifies`, che richiedono di cambiare il modello. `.serena/`, `core/derive_explain.md` e `core/derive_review.md` non tracciati, in attesa di decisione.

## Dopo la 1.0, branch `dopo-1.0`, 2026-11-06

Riepilogo: `docs/notte-2026-11-06.md`. Nessuna modifica a `core/`, `network/`, `formal/`, `sdk/`. **Modifiche:** procedura per quattro macchine, pagina per il revisore, elenco di ciò che manca, revisione delle prove Lean, dipendenze, proposta su `CLAUDE.md`, misure rifatte con i file grezzi, test corretti, nodi dei test che muoiono con il genitore, controllo degli assiomi della CI. **Problemi:** la CI della PR #3 è rossa per un difetto del controllo, non delle prove. Due difetti del prodotto annotati e non corretti. **Aperto:** merge e tag, enunciati Lean deboli. I difetti D1 e D2 sono stati corretti dopo, in `339a6b0`.

**`OPEN`: un evento fermo in un test su processi veri, una volta in CI, causa in CI non accertata.** `tests/test_separate_hosts.py::test_a_measure_on_real_processes_says_what_happened`, sul commit `858be80`, [log della CI](https://github.com/PaoloAmodio001/P-System/actions/runs/42216234420): `TimedOut: 4 NODES NOT AT NONCE 53` dopo 600 secondi di `wait_for`. `1 failed, 3241 passed`. Di quel giro non esistono né log né stati, quindi nulla di ciò che segue è una prova su quel fallimento.

### Branch `diagnosi-blocco`, 2026-11-06. Solo test e script, nessuna modifica al prodotto

**Modifiche.**

- `scripts/measure_network.py`: alla scadenza, per ogni nodo, `API_NOT_ANSWERING`, `API_ERROR`, `EVENT_NOT_RUN` o `EVENT_RUN`, cosa ha detto durante l'attesa, e il confronto degli stati. Le radici si confrontano solo tra nodi allo stesso punto; gli altri sono elencati come non confrontati. Lo script esce con 3, con la diagnosi su stderr e in `--failure-dir`; `--node-log` e `--collect-logs` portano i log.
- `tests/failure_evidence.py`: a ogni fallimento del test copia in `test-failures/` (o `$PSYSTEM_FAILURE_DIR`) log, store e diagnosi, con due dump dei thread via `SIGUSR1`. Confronta gli store nonce per nonce: chi ha votato, chi ha il certificato. Stampa il riassunto, così finisce nel log della CI.
- `scripts/netem_lab.py`: passa i nuovi argomenti. **Il comando per Docker è controllato solo come testo, non eseguito.**
- `scripts/probe_stuck_event.py`: le sonde qui sotto, ripetibili.

**Misure, `EMPIRICAL`, su questa macchina con 4 CPU, Python 3.14, codice di `620c5eb` più la diagnosi.** Comandi: `python scripts/probe_stuck_event.py <modo>`.

| Prova | Risultato |
|---|---|
| Il test intero ripetuto: libero, 2 CPU occupate, 1 CPU affollata | 160 esecuzioni, nessun evento fermo. Una sola fallita, all'avvio, per una porta presa da un'esecuzione parallela della prova stessa |
| `cut --links 1`: 1 connessione di `node-0` tagliata durante una raffica di 50 | 0 ferme su 8 (e 0 su 8 con la prima sonda) |
| `cut --links 2`: 2 connessioni | **8 ferme su 8**, con radici concordi e tutti con 3 peer, senza movimento per altri 15 s. La prima sonda: 16 ferme su 16 con 2 o 3 tagli, senza movimento per 90 s |
| `resend`: gli stessi eventi inviati di nuovo a `node-0` | Sbloccati in circa 0,15 s, 4 su 4 |
| `links`: **nessun guasto**, connessioni tra nodi finite dopo il ritorno di `wait_connected` | In 15 esecuzioni su 15, 20 connessioni in tutto, entro 0,19 s |
| `burst --pause 0.02`: **nessun guasto**, raffica subito dopo `wait_connected` | **1 ferma su 100**; con le stesse condizioni 1 su 25 in una prova precedente. Con 0,05 s, 0,1 s, o da 0 s su 1 CPU occupata: 0 su 25 ciascuna. Con 0 s su 4 CPU libere: 0 su 15. Dopo tre eventi singoli, su 1 CPU occupata: 0 su 25 |

**Cosa si è visto nei casi fermi.** Il nonce più basso è stato votato da tutti e quattro i nodi e nessuno ha il certificato. Solo `node-0` poteva formarlo, quindi i voti non gli sono arrivati o non li ha contati. Nessun disaccordo sugli stati, tutte le API rispondono, tutti vedono 3 peer. Il tempo osservato è al massimo 90 s: "per sempre" non è misurato, ma nel nodo non ho trovato nulla che rinvii i voti.

**Ipotesi sul meccanismo, sostenuta ma non osservata direttamente.** Una connessione tra nodi si chiude poco dopo che i nodi si vedono. Ciò che era in coda o in volo si perde e nessuno lo rinvia: `PeerConnection.close()` svuota la coda, e la sincronizzazione porta certificati, non voti. Servono 2 peer su 3 persi per lo stesso nonce. Misurato: tagliare 2 connessioni basta, e senza guasti alcune connessioni si chiudono davvero. **Non misurato:** che nel caso senza guasti le connessioni chiuse siano proprio quelle di quel blocco, il motivo per cui si chiudono (i doppi collegamenti simultanei sono un'ipotesi), e se si perda la coda o i byte in volo. Il nodo non registra queste chiusure nel log, quindi **anche la nuova diagnosi non le mostrerà direttamente**: mostrerà il segno lasciato negli store.

**Non dimostrato.**

- **Che sia la causa del caso in CI.** La forma è la stessa, ma lì i tre eventi singoli erano già passati, e con eventi singoli prima della raffica non l'ho riprodotto. La finestra osservata qui è di 0,2 s: in CI potrebbe essere più lunga, oppure la causa è un'altra.
- **Che la frequenza sia quella in CI.** 1 su 100 è una sonda costruita per cadere nella finestra.

**Controlli su `48a6631`:** `pytest -q` 3297 passati in 1 h 10 min, comprese le mutazioni della diagnosi, e `lake build` riuscito. Prima del merge in `main`, su `ea2fa46`: CI verde e differenziali con `PSYSTEM_DIFF_SEEDS=15`, 97 passati.

**Sicurezza:** nessun effetto osservato. **Liveness:** è un blocco di un mittente onesto, senza guasti, che il modello non esclude: non è una violazione di una proprietà dichiarata, ma limita l'uso reale, ed è presente in `v1.0.0-rc1`.

### Branch `fix-blocco`, 2026-11-06. Correzione del blocco, nel prodotto

Parte da `diagnosi-blocco`. **Stato del caso in CI: resta `OPEN`.** Il difetto qui sotto è reale e corretto; che fosse quello del giro in CI è compatibile, non dimostrato. Da ora la CI conserva le prove di un fallimento come artifact.

**Causa, misurata.** Con contatori attorno a `PeerConnection`, in un lanciatore fuori dal repository: in 200 esecuzioni, tutte le 486 chiusure riguardano una connessione aperta dal nodo con id più alto. Il nodo più basso la riceve e poi, dal proprio `_reconnect_loop`, richiama, anche se la connessione funziona, e chiude quella in uso. In un blocco catturato (1 su 200), due connessioni di `node-0` sostituite a 8 ms di distanza hanno perso:

| Dove | Messaggi |
|---|---|
| Coda svuotata alla chiusura | 9 voti |
| Scritti e non letti dall'altro | 38 richieste, 1 voto |
| Risposta a una connessione già chiusa, dedotto dai contatori | circa 50 voti |

Spostare la coda sulla connessione che resta non sarebbe bastato.

**Perché esisteva il richiamo.** `6ef4d53` non ha corpo nel messaggio e il piano non ne parla. I suoi test riguardano le chiamate simultanee, che la regola in `_register_peer_connection` risolve anche senza richiamo. Effetto collaterale trovato leggendo il codice: il richiamo sostituiva anche una connessione entrante morta in silenzio. Ora il nodo la scopre alla scrittura successiva della sincronizzazione.

**Modifiche.**

1. `network/node.py`: una connessione viva resta, chiunque l'abbia aperta.
2. `network/quorum.py`: chi raccoglie i voti chiede di nuovo per gli eventi senza certificato: dopo 2 s, poi il doppio fino a 30 s, al massimo 256 richieste per giro, prima chi aspetta da più tempo. Una nuova connessione azzera l'attesa. Si smette con il certificato, con un'altra versione certificata, con l'arresto o la chiusura dell'epoca. I valori sono scelti a giudizio.
3. `.github/workflows/ci.yml`: `test-failures/` come artifact se un test fallisce.

**Prima e dopo, `EMPIRICAL`.**

| Prova | Prima | Dopo |
|---|---|---|
| `test_a_burst_is_not_lost_to_a_call_back`, deterministico | `4 EVENT_NOT_RUN` per 20 s | Passa |
| `test_a_burst_lost_with_two_connections_runs_all_the_same`, deterministico, senza il rinvio | `4 EVENT_NOT_RUN` per 20 s | Passa |
| `links`: esecuzioni con una connessione chiusa dopo `wait_connected` | 15 su 15 | 0 su 30 |
| `cut --links 2` e `--links 3`, durata 30 s | 8 su 8 ferme, per ciascuna | 0 su 16 |
| `burst --pause 0.02` | 1 su 100, 1 su 25, 1 su 200 | 0 su 150 |

Il dato `burst` da solo sarebbe poco: su eventi così rari, 0 su 150 è debole. Contano le prove deterministiche.

**Il caso per cui il richiamo poteva servire.** `test_two_nodes_that_call_each_other_end_on_one_connection`: due nodi che si chiamano a vicenda finiscono su una sola connessione e ci restano, 5 su 5. `test_a_dead_connection_from_the_higher_id_does_not_keep_it_out`: una connessione morta non tiene fuori il peer, con la sincronizzazione. Il primo e il secondo passano anche prima della correzione.

**Certificato formato e non consegnato: recuperato, `EMPIRICAL`.** `test_a_certificate_nobody_got_comes_with_the_synchronization`: il nodo che lo forma non lo invia a nessuno, e gli altri lo ricevono dalla sincronizzazione. Con la sincronizzazione spenta resta su un solo nodo: il test di controllo lo verifica.

**Rivotare non viola i lock.** `voteAllowed` ammette l'evento già votato e nessun altro. `voteLock_runNode` e `no_double_spend` valgono per qualsiasi lista di input, quindi una richiesta ripetuta è solo un input in più. Nessun nuovo teorema. In Python `record_vote` non scrive una seconda riga e rifiuta un'altra versione, e una seconda firma dello stesso nodo conta una volta. Il differenziale già conteggia `vote repeated`.

**Legame con `honest_sender_certifies`.** Nel blocco catturato, sui primi nonce, l'ipotesi di consegna valeva e la conclusione era vera, ma nessun certificato esisteva: il teorema non modella chi raccoglie le firme. La correzione lavora lì, e non dimostra né l'ipotesi né la raccolta. Il teorema resta `CONDITIONAL`, con la consegna come ipotesi esplicita, e il rinvio resta `EMPIRICAL`. Nessuna garanzia di liveness.

**Limiti rimasti.**

- **Riavvio:** chi raccoglie perde quanto aveva in memoria. Tocca al client inviare di nuovo. **Superato sul branch `robustezza`, qui sotto.**
- **Nodo morto:** finché chi ha ricevuto l'evento non torna, nessuno raccoglie per lui. Il client deve inviare altrove.
- **Chiusura di un'epoca:** svuota la raccolta, e i relativi eventi non vengono più chiesti.
- **Mittente con due versioni:** può non arrivare mai a un quorum. Il rinvio continua ogni 30 s finché la voce non cade per i motivi sopra.
- **Recupero lento su molti eventi:** 256 a giro, ogni 5 s con la configurazione predefinita: circa 51 eventi al secondo.
- **Connessione morta in silenzio:** si scopre solo scrivendo, e se la rete scarta i pacchetti senza errore serve il timeout di TCP, perché non c'è keepalive. Senza sincronizzazione (`sync_interval = None`, non ammesso dalla configurazione del servizio) un peer resta fuori: `test_without_a_synchronization_a_dead_connection_keeps_a_peer_out`.
- **Chiamate davvero simultanee:** la regola chiude ancora una delle due connessioni. Non osservato dopo la correzione, ma non escluso: lì copre il rinvio.
- **Non rimisurato:** `docs/BENCHMARKS.md`.
- **`v1.0.0-rc1` contiene il difetto.**

### Branch `robustezza`, 2026-11-07. Rinvio dopo un riavvio, metriche e allarme

Parte da `main` dopo il merge della PR #4 (`a269b6c`). **La linea `prove-forti` e la demo sono sospese per decisione di Paolo.**

**Modifiche.**

- **Store, schema 6:** tabella `gathering`, con `event_id` ed `epoch`. Evento e firma del mittente sono già in `votes` e `vote_evidence`. La riga si scrive nella stessa transazione del voto, quindi nessun fsync in più: una risposta `202` implica che la riga è su disco. I file dello schema 5 si migrano all'apertura. **Un binario precedente rifiuta lo schema 6: un ritorno indietro richiede un backup fatto prima.**
- **Driver:** al riavvio riprende gli eventi e li chiede subito. Il proprio voto si firma di nuovo quando tocca all'evento, e non all'avvio, perché un firmatario esterno rallenterebbe la partenza. I voti raccolti dagli altri erano in memoria: si richiedono.
- **Metriche:** `psystem_events_gathering`, `psystem_gathering_oldest_seconds`, `psystem_vote_requests_resent_total`, `psystem_connections_replaced_total`. `/metrics` esisteva già.
- **Allarmi:** `PSystemEventStuck` e `PSystemConnectionsReplaced`, con la procedura in `docs/OPERATIONS.md`. Soglie a giudizio. `psystem_gathering_oldest_seconds` non era nel piano: un conteggio segue il traffico e non distingue un evento fermo.
- **Test esistenti:** i collegamenti fermati dal proxy hanno una finestra di 0,2 s, trovata qui. I test deterministici di `fix-blocco` ora aspettano che si chiuda.

**Risultati, `EMPIRICAL`.** `test_a_node_killed_while_gathering_finishes_when_it_comes_back`: `kill -9` dopo il `202`, con nessuna risposta arrivata. Prima della modifica `4 EVENT_NOT_RUN` per 20 s; dopo, tutti eseguono senza che il client invii di nuovo.

**Riavvio di uno store ripristinato:** non firma nulla, come richiede `mark_restored`, ma raccoglie i voti degli altri, e gli serve un voto in più. Le prove di sicurezza non cambiano: chiedere voti non è un voto, e l'evento è firmato dal mittente.

**Limiti.**

- **Voti divisi:** un evento con voti divisi resta nei rinvii fino alla fine dell'epoca. Nessuno può sapere che non arriverà mai a un quorum, e nessun nodo sceglie. Costa una richiesta ogni 30 s per evento, sopravvive al riavvio, e tiene acceso `PSystemEventStuck`. Se l'epoca non si chiude mai, resta per sempre. Per farlo cessare serve una chiusura, che è una decisione del governo.
- **L'età si azzera a un riavvio:** `psystem_gathering_oldest_seconds` conta da quando il processo ha iniziato a chiedere.
- **Nodo perso per sempre:** nessuno chiede per lui. Il mittente deve inviare altrove. Il file ha le righe, ma nessuno le legge.
- **Chiusura di un'epoca:** cancella le righe, e quegli eventi vanno inviati di nuovo. Resta il limite di `fix-blocco`.
- **Eventi senza prova del mittente, da file molto vecchi:** non si riprendono.
- **Non rimisurato:** `docs/BENCHMARKS.md`. La scrittura di un certificato ora fa una `DELETE` in più, nella stessa transazione.

### Linea successiva: industrializzazione operativa, branch `industrializzazione-operazioni`

Avviata il 2026-11-07 su richiesta di Paolo di proseguire senza altre campagne di test intermedie.
Il lavoro viene strutturato per fasi indipendenti, senza merge automatico su `main`.

- **Piano:** `docs/INDUSTRIALIZATION-PLAN.md` ordina le linee di prodotto: operazioni, backup e upgrade,
  API e integrazione, metriche, prestazioni, scalabilità, deployment e sicurezza.
- **Primo incremento:** `/readyz` separa la liveness (`/healthz`) dalla readiness operativa. È pubblico,
  non limitato, restituisce `503` in halt; durante l'avvio il socket HTTP non è ancora esposto e non
  implica disponibilità del quorum.
- **Preflight di deployment:** `psystem validate --config ... --json` controlla configurazione, identità
  della genesi e dipendenze TLS senza aprire o migrare lo store. systemd lo esegue prima del nodo.
- **Secondo incremento:** il benchmark quorum accetta `--senders N` e genera flussi indipendenti con
  nonce separati, riportando conteggi per mittente, radici e conteggi finali dei nodi. Il default resta
  compatibile con la misura storica; i numeri multi-mittente non sono ancora pubblicati.
- **Terzo incremento, API/integration:** le risposte HTTP espongono `X-Request-ID` correlabile e il client
  SDK conserva l'ultimo identificatore. `submit_with_retry` e `submit_many_with_retry` ripetono solo gli
  stessi eventi firmati dopo errori di connessione, `429` o `503`; non generano nuovi nonce e non fanno
  passare l'accettazione locale per certificazione. Il contratto è documentato in `docs/API.md` e gli
  schemi di risposta sono descritti in `docs/openapi.json`.
- **Stato:** `EMPIRICAL` fino alla verifica della suite e della CI. Restano `OPEN` audit, prove su macchine
  separate, esercizio indipendente e pilota.

## Stato al 2026-11-04: da leggere per riprendere

**Vedi anche il riepilogo del programma verso la 1.0, qui sotto. Stato al 2026-11-05. Fatte: fase A, gran parte di B, D, E, F e G per la parte che non richiede persone esterne. Di C fatti gli asset; gli oggetti con stato proprio richiedono ancora un caso d'uso reale. Non raggiungibile da qui: H, e tutto ciò che richiede terzi. Il sistema non è pronto per l'industrializzazione: vedi `ROADMAP.md` e `docs/VALIDATION-PLAN.md`.** Paolo ha dato il via su tutto il 2026-11-05. Il secondo passo dello stesso giorno è qui sotto.

### Programma verso la 1.0, branch `verso-1.0`: riepilogo per passo

Le soste del programma sono diventate proposte in `docs/proposte/`, ciascuna in un commit prima del codice, su richiesta di Paolo. **Il branch è partito da `hardening-2` prima del merge della PR #2, contro quanto chiedeva il programma**. Dopo il merge della PR #2 è stato ribasato su `main` (`6aad963`), senza conflitti.

- **Passo 1, fatto.** Hook di pre-commit. `test_a_long_frame_gets_more_time` non dipende più dai buffer della macchina. Corrette tre incoerenze di `CLAUDE.md`, con il testo vecchio e nuovo nel commit. Il piano diceva che `48a1d72` non era stato pushato: è nella storia di `main`, e ora lo dice.
- **Passo 2, fatto.** Istantanee firmate da un quorum e potatura opzionale. Riavvio di 50 000 certificati da 20 s a 0,9 s, 0,1 s con potatura. `QuorumSnapshot.lean`. Gli id degli eventi eseguiti crescono ancora.
- **Passo 3, fatto, con una scelta che il programma non elencava.** Nessun voto sulle chiusure: un blocco sull'ordine del governo e qualsiasi quorum di rapporti. Toglie il blocco tra due proponenti. Resta quello di un governo che firma due ordini. `QuorumReports.lean`. **È la parte più nuova e meno esaminata.**
- **Passo 4, fatto.** Connessioni mute, inondazioni di firme e di richieste, buffer senza limite, prove ricopiate: ognuna con un attaccante che prima vinceva. I valori dei limiti sono scelti a giudizio.
- **Passo 5, in parte.** Script per macchine separate e laboratorio con `tc netem`. Misurato su container su **una** macchina. Le macchine separate restano **non misurate**.
- **Passo 6, fatto.** `n = 5f+1` con sblocco, dimostrato per ogni `f`, con il controesempio per `3f+1` per ogni `f`. Implementato, spento per impostazione predefinita, con il differenziale E.
- **Passi 7, 8.** Preprint pronto da leggere, non pubblicato né inviato: la decisione è di Paolo. Pacchetto per l'audit scritto.
- **Passo 9, verifica finale.** La prima suite completa dopo il passo 4, su `a9edb19`, ha dato 21 fallimenti: 3 divergenze con Lean e un controllo collegato, 17 mutazioni disallineate. Mostrata la divergenza a Paolo, che ha scelto l'opzione A: il differenziale ora segue la regola del nodo, il più piccolo id eseguibile. Prova di resistenza su `a9edb19`: 3 ore e 5 minuti, 55 campagne, 0 insicure. **È precedente alla correzione dell'SDK `9b97548`.** Commit di suite completa e differenziali a 15 seed: nella descrizione della PR, perché un commit non può contenere il proprio esito. La ricerca non ha trovato chiavi o token nel codice o nella cronologia. I documenti sono stati confrontati con codice e prove con i controlli di `tests/test_documents.py` e a mano sulle parti di stato, non frase per frase.

**Problemi.**

- La CI della PR #2 è stata rossa tre volte, e ogni giro completo ha trovato un test diverso: due mutazioni che dipendevano dal carico, una porta occupata all'avvio, un thread che moriva sotto carico (questo era un difetto del prodotto, corretto con un test), una mutazione sulle note dell'elenco di revoca. Il primo giro era una parola vietata in un commento Lean, che il mio controllo locale non vedeva.
- Le mutazioni si sono disallineate di nuovo dopo i refactor dei passi 2-4: 11 fallimenti alla prima suite su `04a8cc7`, poi 17 su `a9edb19`. Riallineate e rieseguite. L'hook lancia solo i test veloci, quindi tra il passo 4 e `a9edb19` nessuno ha visto la divergenza sull'ordine del buffer: è il limite di quel controllo.
- La prova di resistenza ha trovato un difetto dell'SDK: una risposta troncata sollevava un'eccezione che nessuno si aspettava. Corretto in `9b97548`, con un test che fallisce prima e passa dopo.
- Una prima versione del buffer rendeva casuale l'ordine del log: un test esistente l'ha mostrato, fallendo a volte.
- Uno script di misura è fallito perché zsh non divide i parametri come pensavo, e una misura si è fermata perché superava la finestra di `max_nonce_ahead`: era un limite reale del sistema, ora scritto nei documenti.
- Il riferimento "Guerraoui DISC 2021" del programma non esiste con quel primo autore. Il lavoro di DISC 2021 sul tema è di Kuznetsov, Pignolet, Ponomarev e Tonkikh (Pastro), e il preprint citerà quello. Va confermato che fosse quello inteso.

### Secondo passo del 2026-11-05, branch `hardening-2`: modifiche

Paolo ha autorizzato il merge della PR #1 e ha dato autonomia di decisione.

- **Falla grave corretta: chiavi delle epoche finite.** Con le chiavi di un comitato chiuso, rubate dopo la chiusura, un nodo di un'epoca successiva eseguiva un trasferimento mai firmato dal mittente: cambiare comitato non proteggeva da una chiave rubata. Ora un certificato di un comitato finito vale solo per un evento nei blocchi. Dimostrato: `accepted_complete`, `old_keys_no_double_spend`. Limite formale: un mittente che ha firmato due versioni, entrambe riportate.
- **Blocco definitivo corretto: morte di chi propone.** Un proponente caduto al momento sbagliato e un nuovo tentativo fermavano l'intero comitato per sempre. Ora i membri conservano la chiusura votata e la offrono, e chi ha votato può finirla da solo. Dimostrato: `blocking_closure_is_seen`, `retry_gets_every_vote`. Resta `split_closures_block`: due proponenti insieme possono ancora bloccare un'epoca.
- **Interrogare lo stato fermava il nodo.** `/v1/status` era quadratico sotto il lock: 32 secondi con 2000 eventi. Trovato da una campagna di guasti lunga, invisibile a tutti i test con pochi eventi.
- **Altri difetti corretti.** Un peer che non legge rallentava tutti gli altri. Un'epoca oltre circa 12 000 eventi non poteva chiudersi. I certificati fallivano la verifica rigorosa di Python. L'API della demo in container era irraggiungibile, quindi l'esempio del README non poteva funzionare.
- **Aggiunte.** Differenziale D tra un validatore e Lean sulle epoche; guasti di rete iniettati tra processi veri e prova lunga (`tests/chaos.py`, `scripts/soak.py`); firmatario separato con proprio blocco del voto; chiavi cifrate; TLS e limiti sull'API; revoca a elenco; OpenAPI; allarmi; bozza del preprint, non pubblicata.
- **Fase C, decisione presa in autonomia.** Asset come conti `titolare/emittente.nome.quantità`: non cambiano il formato degli eventi né le prove. Gli oggetti con stato proprio restano fuori, perché cambierebbero entrambi e serve ancora un caso reale.
- **Lean.** 160 teoremi, 22 moduli, solo i tre assiomi standard.

### Problemi del secondo passo

- **Un altro commit con un test veloce fallito**, per la stessa causa di `48a1d72`: il comando non si fermava sull'errore. Non pushato, corretto con un amend prima di ogni altro commit. Dopo, il commit parte solo a controlli verdi.
- **Un'eccezione nel controllo di revoca uccideva il thread di sincronizzazione.** L'ho introdotta io in questo passo, l'ha mostrata un avviso di pytest. Corretta con un test; ora la suite completa tratta queste eccezioni come errori.
- **18 mutazioni si erano disallineate** per i refactor, e un test non vedeva più il comportamento nuovo. Altre 14 mutazioni sono sopravvissute quando le ho scritte: 13 hanno richiesto test più forti o bersagli corretti, una era equivalente ed è stata tolta con la motivazione.
- **Durata delle prove.** Le campagne da 40 secondi passavano: il difetto quadratico è emerso solo a 120 secondi. Una prova di qualche ora su una macchina non equivale a settimane su macchine separate.

### Passo del 2026-11-05: modifiche

- **Difetti gravi trovati e corretti.** (1) Due processi non potevano collegarsi: ogni processo creava la propria CA temporanea, quindi il sistema aveva sempre girato in un solo processo. (2) Un peer poteva dichiarare il `node_id` di un altro. (3) Lettura e scrittura simultanee corrompevano TLS. (4) Un nodo su `0.0.0.0` annunciava quell'indirizzo, rompendo le riconnessioni. (5) Un `epoch` enorme in una richiesta dava `OverflowError` da SQLite, trovato dal fuzzing nel codice appena scritto. (6) Un messaggio oltre il frame uccideva il thread di lettura.
- **Lean.** 39 teoremi in più, 143 in tutto, solo i tre assiomi standard: vedi `docs/PROOF-OBLIGATIONS.md`.
- **Epoche.** Governo a soglia, rapporti, una chiusura certificata, blocchi portati avanti. Un `(sender, nonce)` riportato si rivota solo per l'unica alternativa riportata: è questa la forma del riporto dei blocchi, e la decide il teorema.
- **Servizio.** `psystem`, API `/v1`, metriche, log JSON, `Wallet`, `ChainVerifier`, container, systemd, backup, ripristino che si astiene.
- **Prestazioni.** Il limite misurato è `fsync`. Scrittura a gruppi: circa dieci volte su ext4 con lotti da 50. `docs/BENCHMARKS.md`.

### Problemi del passo

- **Un commit (`48a1d72`) è stato fatto con un test veloce fallito**, perché il comando non si fermava sull'errore. Il test è corretto nel commit dopo. **Correzione del 2026-11-05:** qui c'era scritto "non è stato pushato". Il commit era fermo in locale quando è stato scritto, ma è poi arrivato su GitHub ed è nella storia di `main` con la PR #1. La storia non si riscrive: l'hook di pre-commit impedisce che si ripeta.
- **Differenziali con 15 seed non eseguiti prima del merge della PR #1**, come la regola chiedeva. Una revisione esterna li ha eseguiti dopo il merge, il 2026-11-05: 30 passati (dato riferito dalla revisione, non rifatto qui su quel commit). Per la PR #2 sono stati eseguiti prima del merge: 45 passati su `c621828`.
- **Le prime due esecuzioni dell'integrazione continua sono fallite** su test legati all'ambiente: una profondità di JSON insufficiente per lo stack di quel runner, e una mutazione probabilistica sui 2 core. Corretti entrambi, il secondo con test deterministici.
- La prima ipotesi sulla latenza, Nagle, era sbagliata: `TCP_NODELAY` è giusto ma non cambiava la misura. Il limite era `fsync`.

### Cosa resta aperto

Vedi la tabella in `ROADMAP.md`. Soprattutto:

- **Serve qualcuno di esterno:** audit di codice e crittografico, test di penetrazione, revisione del protocollo, Jepsen, operatori indipendenti, pilota, consulenza legale. Il preprint va scritto e deciso da Paolo.
- **Fase C:** fatti gli asset. Per gli oggetti con stato proprio, un utente potenziale deve dire se servono, prima di cambiare il formato degli eventi.
- **Tecnico:** prove su macchine separate; prove lunghe settimane; HSM o KMS; nessuna istantanea né potatura del log; una catena falsa mostrata a chi entra dalla genesi, con le chiavi del governo rubate.

### Riepilogo dell'ultimo passo

**Passo del 2026-11-04, richiesta di Paolo di portare il sistema verso l'industrializzazione.** Fatta l'analisi della Fase A di `CLAUDE.md`, con la tabella degli ambiti in `ROADMAP.md`. Il sistema non è pronto per l'industrializzazione, e parte di quello che manca non dipende dal codice: audit, prove lunghe, operatori indipendenti, pilota.

- **Mutazioni di 5.1, 5.2 e 5.4 ricreate in `pytest`:** `tests/test_quorum_certificate_mutations.py` (51), `tests/test_quorum_messages_mutations.py` (30), `tests/test_quorum_vote_store_mutations.py` (39), con `tests/mutation_support.py`. Tutte rilevate. Vale solo il codice d'uscita 1: una mutazione che non compila non conta, e ha già smascherato un errore nell'elenco.
- **Lacune trovate così:** sei mutazioni sopravvivevano perché mancava il test. Nessun bug nel codice: `members` non tupla, membro di tipo sbagliato con la lunghezza giusta, radice che sembra valida, chiavi di tipi misti, oggetto simile a un evento, campo esadecimale numerico. I test ci sono ora. Inoltre il test sullo store chiuso ora controlla il messaggio. Fuori dall'elenco, con il motivo scritto nei file: `self.f < 0`, che cambia solo il testo dell'errore, e l'ordine di `votes()`, da cui nulla dipende.
- **Limite:** le mutazioni dello store non raggiungono i test con un processo separato (crash, due processi), che importano il modulo vero.
- **Integrazione continua:** `.github/workflows/ci.yml`: `lake build`, parole vietate e assiomi nelle prove, suite completa. Fallisce se un test viene saltato, perché senza `lake` i differenziali si saltano da soli.
- **Documenti corretti, perché dicevano il falso dopo la 5.5:** «not implemented» in `docs/PROOF-SCOPE.md`, `docs/PROOF-OBLIGATIONS.md`, `docs/FORMAL-SPECIFICATION.md`, `docs/CLAIM-TRACEABILITY.md`; `README.md` con i 449 test. La revisione finale delle etichette resta alla 5.7.
- **Da decidere da Paolo:** `CLAUDE.md` cita `PROOF-SCOPE.md` nella radice, ma il file è `docs/PROOF-SCOPE.md`. `CLAUDE.md` non è stato toccato oltre alle modifiche di Paolo, committate così come erano.

**Regole e passo 1, 2026-11-04.** `CLAUDE.md` ha le regole permanenti e il nuovo obiettivo. `ROADMAP.md` è tutta in Python, con le decisioni di Paolo: obiettivo a proprietario singolo, percorso con consenso come possibile fase dopo la 1.0, tre anticipazioni, D1 con governo a soglia `k` su `m`, D2 con soglie configurabili: standard `3f+1`, `2f+1` senza sblocco, opzionale `5f+1`, `4f+1` con sblocco, che è ancora uno schizzo e non una promessa.

**Divisione della suite.** Marker `slow`, assegnato in `tests/conftest.py`: tutti i `*_mutations.py` e i file con `differential` nel nome.

### 5.6 fatta, 2026-11-05

- **Punto aperto 2 chiuso.** `DuplexTLSStream` in `network/secure_transport.py`: socket non bloccante, lock su ogni chiamata SSL, attesa fuori dal lock. Prima della correzione falliva circa un'esecuzione su tre, con `BAD_RECORD_MAC` o `RECORD_LAYER_FAILURE`. `tests/test_tls_duplex.py` usa 20 esecuzioni per questo. La causa misurata è la chiamata concorrente sullo stesso oggetto SSL, ma l'ipotesi sui ticket di TLS 1.3 non è stata verificata né serve più: il rimedio toglie la concorrenza.
- **Invii con scadenza.** 5 secondi più un secondo per MiB. Un peer che non legge viene chiuso e il broadcast prosegue. Resta che i peer dopo di lui attendono quella scadenza: i broadcast sono sequenziali.
- **Sincronizzazione.** `CERTIFICATE_SYNC_REQUEST` porta il prossimo nonce per mittente, `CERTIFICATE_SYNC` risponde a lotti da al massimo 4 MiB. Parte alla connessione e ogni `sync_interval` secondi. Un lotto si ferma al primo certificato invalido, e quelli già noti non richiedono verifiche.
- **Differenziale C.** `tests/test_quorum_differential_network.py`: tre nodi onesti e un membro malevolo su TLS reale. Equivocazione, certificati falsi, frame e messaggi malformati, peer che non legge, nodo assente, riavvio, traffico casuale, due certificati in conflitto.

**Limiti della 5.6.**
- `EMPIRICAL`, con `n = 4`, `f = 1`. Nessun confronto con Lean e nessun risultato di liveness: un nodo recupera solo se la rete consegna.
- Il riavvio qui è `stop` e un nuovo `Node`. `SIGKILL` è provato altrove per voti e arresto, non su TLS reale.
- Un nodo fermato non diffonde la prova di arresto: un altro nodo si ferma solo se riceve i due certificati.
- Il costo di una richiesta cresce con il numero di mittenti, fino a 100.000: oltre, i mittenti in eccesso vengono richiesti da capo, il che costa traffico ma resta corretto.
- Le risposte espongono il log a chiunque abbia un certificato TLS valido della CA, anche fuori dal comitato. Il comitato non è legato al certificato TLS: vedi fase E.

### Regole di lavoro in vigore

- Lavorare su `byzantine-quorum`. Su `main` si porta solo con il via di Paolo: vedi `CLAUDE.md`.
- Le regole generali sono in `CLAUDE.md`, sezione "Regole di lavoro permanenti".
- Se un differenziale trova una divergenza tra Python e `runNode`, **non correggerla**: fermarsi e mostrare il caso minimo e la diagnosi. L'errore può stare nel Python, nel driver, nel modello o nel generatore.
- **Prima di unire `byzantine-quorum` a `main`:** `PSYSTEM_DIFF_SEEDS=15 pytest -q tests/test_quorum_differential.py tests/test_quorum_differential_node.py`.

### Dove si trova il codice

| Riferimento | Commit | Contenuto |
|---|---|---|
| `origin/byzantine-quorum`, `byzantine-quorum` locale | vedi `git log` | Tutte le fasi fatte |
| `origin/main` | `9a0aed3` | Fasi 0-4 più le correzioni di rete. Nessun codice della modalità quorum |
| `main` locale | `1139303` | Fermo e indietro rispetto a `origin/main`. È normale: nessuno lo ha aggiornato |

### Stato delle fasi

| Fase | Stato | Contenuto | Commit |
|---|---|---|---|
| 0 | Fatta | Decisioni e obbligo O7 | `c6eceb1` |
| 1 | Fatta | Modello `Quorum.lean` | `5348540` |
| 2 | Fatta | `no_double_spend` | `2a038ac`, `5f9f388` |
| 2b | Fatta | Il teorema non è vuoto, per `n = 4`, `f = 1` | `75da58d`, `2ac61ef` |
| 3 | Fatta | `state_is_derive` e `autoImplicit = false` | `40732cd`, `7174e43`, `b1c254d` |
| 4 | Fatta | `convergence_after_exchange` | `e243bb5`, `18bc871` |
| 5.0 | Fatta | `delivered_certs_agree`, `executed_authorized`, driver `quorum_check` | `d0291bf`, `2d95651`, `7c42121` |
| 5.1 | Fatta | `Committee`, `Vote`, `QuorumCertificate`. Mutazioni ricreate in `tests/test_quorum_certificate_mutations.py` | `ac553d6` |
| 5.2 | Fatta | `SqliteVoteStore` e test di crash. Mutazioni ricreate in `tests/test_quorum_vote_store_mutations.py` | `cdfd1fb`, correzione del test `25fbf57` |
| 5.3 | Fatta | `QuorumReplica`, differenziale A, 31 mutazioni in `pytest` | `da4b340`, `18d6279`, `828c3c0`, documento `eb5707b` |
| 5.4 | Fatta | Validazione degli eventi e messaggi. Mutazioni ricreate in `tests/test_quorum_messages_mutations.py` | `0491cbc`, `1b13ace` |
| Fuori piano | Fatta | `receive_loop` su frame malformato. Il bug è anche su `main` | `cd77718` |
| Fuori piano | Fatta | Handshake: JSON annidato, connessioni mute, risposta annidata lato client. Connessione che sopravvive a `stop`, test in `fd98fb0`. I bug sono anche su `main` | `7f29574`, `9551c5f`, `5322059`, `fd98fb0` |
| 5.5 | Fatta | Punto 1: un frame alla volta in `PeerConnection.send`, il bug è anche su `main`. Punto 2: prova di arresto durevole, schema v2. Punto 3: `QuorumDriver`. Punto 4: collegamento in `Node`. Punto 5: differenziale B. Punto 6: test di comportamento | `0acac14`, `31ce78c`, `1202eac`, da `50bb48e` a `d119fd4`, `b166ccb`, `5a7def4`, `520b581` |
| 5.6 | Fatta | Duplex TLS, invii con scadenza, sincronizzazione, differenziale C | `3e5ca59`, `af5b30c` e seguente |
| Fase A, parte senza soste | Fatta | Integrazione continua, correzione dei documenti superati | vedi `git log` |
| 5.7 | Fatta | Mutazioni di 5.1, 5.2 e 5.4 in `pytest`, documenti ed etichette | vedi `git log` |
| 6 | Fatta | Differenziali A e B avversari sul modello, C su TLS reale | vedi sopra |

**Ultima verifica:** vedi il riepilogo in fondo all'ultimo commit e l'esecuzione dell'integrazione continua su quel commit. I conteggi cambiano a ogni test nuovo, e qui diventerebbero falsi.

### Cosa resta da fare

**5.5, integrazione in `Node`: fatta.** Resta qui il piano com'era, per confrontarlo con quello che è stato fatto (difficoltà alta, il rischio maggiore del piano):

- Parametro `quorum=` in `network/node.py`. Con `quorum=None` il percorso resta quello attuale e i test esistenti non cambiano. La logica nuova sta fuori da `node.py`.
- `Node` rifiuta di partire se il suo stato iniziale ha un'altra radice rispetto al comitato.
- Messaggi nel ramo nuovo di `_handle_peer_message`:

| Messaggio | Comportamento |
|---|---|
| `VOTE_REQUEST` | `auth` verifica la firma e `sender == identity_id`; poi blocco, commit, firma, risposta `VOTE`. Nessun invio con il lock tenuto |
| `VOTE` | Chi aggrega verifica e accumula. A `2f+1` firme distinte diffonde `CERTIFICATE`, scartando prima le firme errate |
| `CERTIFICATE` | Se valido entra in un buffer, poi si tentano i pendenti in ordine di id fino a punto fisso. Quelli invalidi si scartano |

- `self.local_events` è il log e `self.state` il suo risultato, e i test verificano che coincida con `StateDeriver.apply_events`.
- Ingressi chiusi in modalità quorum: `receive()`, `merge_events()` e `reconcile()` sollevano un errore. `receive_signed`, `SIGNED_EVENT_SYNC` e `KNOWLEDGE_RESPONSE` registrano solo prove, senza eseguire.
- Due certificati validi in conflitto: il nodo si ferma, conserva la prova, non sceglie, e `status()` dà `CONFLICTED`.
- `QuorumReplica` non è thread-safe: `Node` deve serializzare le chiamate.
- Va definito il comportamento se due processi aprono lo stesso file di voti.
- **Test:** differenziale B con circa 500 casi attraverso `_handle_peer_message` con messaggi codificati, confrontando con Lean lo stato *pubblico* del nodo e i voti letti dal disco. Il nodo registra la traccia degli input passati alla replica, tentativi compresi. Ogni firma in uscita deve corrispondere a un voto registrato. Almeno una mutazione fuori dalla replica. Un test P15 in modalità quorum che verifica l'assenza del fork, lasciando invariato `tests/test_p15_byzantine_safety.py`. Permutazioni degli stessi certificati danno lo stesso stato.

**Punti della 5.5, un commit per punto, approvati da Paolo il 2026-11-04:**

1. Lock di invio in `PeerConnection.send`. Fatto.
2. Prova di arresto durevole in `SqliteVoteStore`, schema v2: salva i due certificati in conflitto e li riverifica all'apertura. Fatto. Il controllo sui due certificati sta in `_is_halt_proof`, che il punto 3 può riusare.
3. `QuorumDriver` in `network/quorum.py`, senza rete né `Node`: riceve input e restituisce i messaggi da inviare. Un certificato invalido non ferma mai il nodo. Il buffer dei certificati non ha limite, perché un limite farebbe dipendere il risultato dall'ordine di arrivo. Fatto. La replica del nodo riceve `auth` da chi la crea, ma è il driver a controllare firma e `sender`: il punto 4 deve deciderne il collegamento.
4. Collegamento in `Node` con `quorum=QuorumConfig(...)`: logica sotto `_state_lock`, invii fuori dal lock, `VoteStoreError` chiude la connessione e non parte nessuna firma. Fatto. **Solo nei commit del punto 4** (da `50bb48e` a `d119fd4`) l'unica riga cambiata di `node.py` è `known`, che con `quorum=None` aggiunge una lista vuota, e nessun test esistente è stato modificato. Questo non significa che il percorso storico sia identico a `main`: vedi la sezione sulle correzioni di rete.
5. Differenziale B, circa 500 casi, con mutazioni fuori dalla replica. L'input per Lean nasce dai messaggi, non dalla traccia della replica. Fatto: `tests/test_quorum_differential_node.py`, 500 casi per seed, 28 mutazioni. Differenza dal piano: una firma errata non genera input, e solo un mittente che non è un'identità diventa riga `U`.
6. Test di comportamento: P15 in modalità quorum, voti divisi, permutazioni, riavvio dopo l'arresto, un test breve su TLS reale. Fatto: `520b581`, `tests/test_quorum_byzantine.py`, 20 test e 9 mutazioni. Differenza dal piano: su TLS gli scenari sono due, e oltre al riavvio c'è la morte del processo con `SIGKILL`, per l'arresto e per il voto.
7. Aggiornamento di questo file. Fatto. Le etichette restano alla 5.7.

**Decisioni approvate per la 5.5:** il nodo aggrega solo gli eventi inviati da lui. L'arresto blocca anche i voti e sopravvive al riavvio. Se due processi aprono lo stesso file di voti, `Node` rifiuta di partire, con un `flock` su `<file>.lock` (non affidabile su NFS).

**5.6:** `CERTIFICATE_SYNC` a lotti (il transport ha un limite di 16 MB) e `reconciliation_protocol.py`. Differenziale C: 4 nodi su TCP/TLS reale con un nodo malevolo, pochi scenari. `no_double_spend` e `convergence_after_exchange` verificati come proprietà sulle run multi-nodo.

**5.7:** le mutazioni di 5.1, 5.2 e 5.4 sono fatte, e le frasi «not implemented» sono corrette. Resta la revisione finale dopo la 5.6. Etichette previste: `FORMAL (model)` per i teoremi, `EMPIRICAL (Python)` per il collegamento. La modalità storica va dichiarata senza garanzie bizantine.

### Decisioni prese

1. Il quorum decide tra alternative in conflitto: nessun nodo sceglie, e un evento vale solo con il certificato. Quale alternativa passa dipende dalla rete, e può non passarne nessuna.
2. Comitato fisso `n = 3f+1`: il sistema è permissioned, e la riconfigurazione è fuori.
3. La fase 4 è inclusa.
4. `sender = identity_id` in modalità quorum. Gli alias non servono per spendere.
5. `CONFLICTED` solo se il nodo si ferma per due certificati in conflitto. L'equivocazione semplice resta visibile in `node.equivocations`.
6. Solo i membri del comitato eseguono. Gli osservatori sono fuori, ed è scritto nei limiti.
7. Lemma sull'autorizzazione aggiunto (`executed_authorized`).
8. La validazione dell'evento sta anche in `QuorumCertificate.verify`: `False`, mai un'eccezione.
9. Firma simbolica del driver legata all'intero evento, non solo all'id.
10. Suite con 3 seed di default, 15 con `PSYSTEM_DIFF_SEEDS=15`.

Scelte tecniche da conservare:

- Si firma `canonical()`, non l'id, con tag di dominio e `committee_id`.
- Una sola firma errata invalida il certificato.
- `synchronous=EXTRA` invece di `FULL` nello store.
- Niente controllo del saldo al voto, come nel modello.
- Interi limitati a `2^256 - 1`.

### Limiti noti

- **Non è un refinement:** il legame tra Python e Lean è `EMPIRICAL`. Il differenziale A copre `QuorumReplica`, il differenziale B un solo `Node` attraverso messaggi codificati. La rete reale non è confrontata con Lean.
- **Liveness e totalità:** nessuna garanzia. Un mittente che firma due versioni può bloccare il proprio account, e un certificato può arrivare solo ad alcuni nodi.
- **Convergenza condizionata:** vale solo *se* i log vengono scambiati.
- **Crittografia idealizzata:** nessuna prova su Ed25519 o SHA-256. `auth` è astratto nel modello.
- **Durabilità:** `kill -9` verifica il crash del processo, non la perdita di corrente. Le chiamate `fsync` sono state tracciate una volta a mano, e i test girano su `tmpfs`. Un backup vecchio ripristinato non è rilevabile e conta come guasto.
- **Testimoni di non vacuità:** coprono solo `n = 4`, `f = 1`.
- **Differenziale A:**
  - solo eventi ben formati: la validazione è testata solo sul lato Python;
  - niente riavvii nei casi con collisione di id;
  - i voti sono confrontati come insieme, quindi la restituzione della firma è coperta altrove;
  - le mutazioni girano su un solo seed;
  - il driver Lean è controllato solo da vettori a mano.
- **Mutazioni di 5.1, 5.2 e 5.4:** i conteggi storici (25, 23 e 45) non si possono riprodurre, perché lo script stava in `/tmp` ed è andato perso il 2026-11-04. Contano solo quelle ricreate in `pytest`.
- **Differenziale B:**
  - è `EMPIRICAL`, non un refinement, e confronta un solo nodo per caso;
  - niente socket: i messaggi entrano direttamente in `_handle_peer_message`, dopo un passaggio da JSON;
  - niente collisioni di id, perché il decoder ricostruisce l'evento: restano coperte dal differenziale A;
  - l'arresto non è nel modello: il confronto vale fino all'arresto, poi si verifica che lo stato resti fermo;
  - l'oracolo nel test è codice scritto a mano, come il driver Lean: un errore comune all'oracolo e al nodo non si vedrebbe. Le mutazioni riducono questo rischio, non lo eliminano;
  - gli errori di disco non sono nei casi.
- **Test del punto 6:**
  - sono `EMPIRICAL`, per `n = 4`, `f = 1`: il teorema sul modello è `no_double_spend`, non questi test;
  - le 4000 esecuzioni senza fork passano senza socket, e il membro difettoso è sempre il numero 3. Tra un'esecuzione e l'altra il test cancella certificati e arresto dal file di voti, cosa che un nodo vero non fa;
  - i voti si raccolgono prima delle consegne, quindi non si esplorano gli interleaving tra voti e certificati;
  - i test su TLS sono passati 30 volte su 30, in parte con la suite completa in esecuzione. Non chiude il punto aperto 2: quella misura riguarda messaggi piccoli dopo l'handshake applicativo;
  - le 9 mutazioni escludono i test su TLS e quelli con il processo separato, che quindi nessuna mutazione controlla. Il motivo per cui ogni mutazione muore è stato letto una volta a mano: `pytest` controlla solo che un test fallisca.
- **`Node` in modalità quorum:**
  - su TLS reale ci sono solo due scenari a 4 nodi, con messaggi piccoli e nessun nodo malevolo: tutti gli altri test scambiano messaggi codificati senza socket. Lo scenario con un nodo malevolo resta nella 5.6;
  - i broadcast partono uno dopo l'altro: un peer che non legge trattiene quelli dopo di lui fino alla sua scadenza. Riguarda la liveness, che non è dichiarata;
  - le prove in `signed_events` ed `equivocations` sono in memoria e si perdono al riavvio. Voti, log e arresto restano su disco;
  - un nodo fermato con `stop` non riparte: per ripartire si crea un nuovo `Node`, che ricostruisce dal log;
  - `flock` non è affidabile su NFS.
- **Arresto:**
  - non è nel modello: `runNode` non si ferma, quindi niente di questo è FORMAL;
  - per ripartire serve un intervento manuale, non previsto dal codice;
  - una prova cancellata a mano dal file non è rilevabile, come un backup vecchio, e un test lo dichiara;
  - le 22 mutazioni in `tests/test_quorum_halt_mutations.py` non raggiungono i processi dei test di crash, che importano il modulo vero.
- **Driver:**
  - l'indipendenza dall'ordine di arrivo è una proprietà testata (`EMPIRICAL`) su permutazioni casuali, non un teorema su `QuorumDriver`, e vale per insiemi senza conflitti;
  - il buffer e il registro degli eventi firmati non hanno limite: un mittente può farli crescere con i propri eventi;
  - buffer e aggregazione sono in memoria: dopo un riavvio i certificati in attesa vanno riconsegnati, e l'evento va inviato di nuovo per completare il certificato;
  - se il nodo che aggrega cade, nessun altro completa il certificato finché qualcuno non invia di nuovo l'evento.
- **DoS:** nessuna difesa da nonce arbitrariamente alti o da flussi di firme da verificare.
- **Connessioni mute:** il timeout di 5 secondi sull'intero handshake e il limite di 64 handshake simultanei riducono il problema ma non lo eliminano. Chi tiene occupati tutti i posti, riaprendo le connessioni quando scadono, non ha bisogno di un certificato e continua a tenere fuori i peer onesti. Un test lo dichiara.
- **Costo:** un `fsync` per voto, circa 350-400 voti al secondo su ext4.

### Correzioni di rete portate su `main`

Portate il 2026-11-04 con l'eccezione qui sopra, in fast-forward da `18bc871` a `9a0aed3`. Su `main`: 483 test passati e `lake build` passa. Nessun file della modalità quorum: `network/quorum.py` e i test quorum sono assenti, e `core/attestation.py` è la versione che `main` aveva già, invariata.

**Il branch contiene questi commit con il merge di `origin/main`,** scelto invece del rebase: il branch è già su GitHub, e il rebase avrebbe richiesto un push forzato e invalidato gli hash citati qui. Il merge lascia l'albero identico, e il merge finale su `main` sarà un fast-forward.

Corrispondenza tra i commit, stesso codice e hash diversi:

| Branch | `main` |
|---|---|
| `cd77718` | `ec58b61` |
| `7f29574` | `74d17aa` |
| `9551c5f` | `5a0d001` |
| `5322059` | `01053f6` |
| `0acac14` | `4516490`, con il messaggio che descrive il limite su `recv` e `send`, perché il piano su `main` non c'è |
| `fd98fb0` | `9a0aed3` |

| Commit | Bug su `main` | Chi può farlo |
|---|---|---|
| `cd77718` | Un frame malformato uccide il thread di lettura, e la connessione resta contata come attiva | Un peer con certificato |
| `7f29574` | JSON annidato nell'handshake: il thread che accetta muore, e il nodo non accetta più peer | Un peer con certificato |
| `9551c5f` | Una connessione TCP muta blocca tutti gli altri peer. Contiene anche il nuovo ordine di `stop` | Chiunque raggiunga la porta |
| `5322059` | Risposta annidata all'handshake: il thread di riconnessione muore | Un peer con certificato |
| `0acac14` | Invii concorrenti: frame mescolati su socket, e su TLS sessione corrotta o processo terminato | Thread del nodo stesso, non provato attraverso `Node` |
| `fd98fb0` | Solo il test: una connessione sopravvive a `stop`, e il nodo fermato continua a eseguire. La correzione è in `9551c5f` | Un peer con certificato che finisce l'handshake mentre il nodo si ferma |

**Perché `9551c5f` ha spostato `self._server_controller.stop()`.** Il vecchio `Node.stop` chiudeva le connessioni trovate e solo dopo fermava il server: un handshake in corso poteva pubblicare una connessione che nessuno avrebbe più chiuso. Ora il server si ferma prima, dopo il thread di riconnessione e non all'inizio assoluto di `stop`. Misurato su `origin/main`: dopo `stop` la connessione è ancora registrata, e un evento firmato inviato su di essa porta `bob` da 0 a 8. Sul branch no. Lo spostamento era arrivato senza un test proprio, e il suo messaggio di commit parlava di handshake: lo copre `fd98fb0`.

**Queste correzioni cambiano il percorso con `quorum=None` rispetto al `main` di prima, per scelta.** Ora sono anche su `origin/main`:

- `network/peer_connection.py`: chiusura su frame malformato in `receive_loop`, lock su `send`;
- `network/node_server.py`: un thread e una scadenza per ogni handshake, limite di 64 simultanei, `stop` che termina quelli in corso;
- `network/node.py`: ordine di `stop`, e `open_peer_connection` che cattura `ValueError` e `RecursionError` sulla risposta all'handshake.

Tutto il resto del branch è aggiunto dietro `quorum=`. `network/message.py` ha solo decoder nuovi.

### Punti aperti

1. **Questo file** è stato spostato in `docs/`.
2. **`recv` e `send` simultanei sullo stesso `SSLSocket`: chiuso nella 5.6, con `DuplexTLSStream`. Misure di allora:** Il lock di `0acac14` copre solo gli invii tra loro. Misure su TLS reale, con il lock attivo:
   - se i due lati trasmettono subito dopo l'handshake TLS: su 60 esecuzioni, 12 danno `BAD_RECORD_MAC` o `RECORD_LAYER_FAILURE` e 5 si bloccano;
   - dopo un primo scambio di messaggi: 68 su 68 pulite;
   - attraverso `Node`, che fa l'handshake applicativo prima di avviare la lettura: 40 su 40 pulite, 20 sul branch e 20 su `origin/main`, con messaggi piccoli.

   Non è una garanzia: la causa della finestra iniziale non è stata accertata (ipotesi: i ticket di TLS 1.3). Un prototipo con socket non bloccante e un lock su ogni chiamata SSL ha dato 70 su 70, ma solo come sonda, non in `network/`. Le misure si ripetono con `benchmarks/tls_duplex_probe.py`.

### Incidente del 2026-11-04: arresto della macchina

**Cosa è successo.** La macchina si è fermata verso le 17:39, subito dopo il push di `ef9b3dd`, ed è ripartita alle 17:40. Causa, riferita da Paolo: batteria scarica. Nove oggetti git scritti in quel momento sono rimasti vuoti, HEAD compreso (`bad object HEAD`), e tre reflog e il transcript della sessione avevano una coda di byte nulli.

**Riparazione.**

- Copia di `.git` prima di ogni modifica, in un `tmpfs`: non sopravvive a un riavvio.
- I nove oggetti riscritti da un clone di GitHub con `git hash-object -w`, controllando che l'hash coincidesse. GitHub aveva `ef9b3dd`, quindi nessun oggetto era solo locale.
- Tolti i byte nulli in coda ai tre reflog. Le voci di `5322059` e `ef9b3dd` non ci sono più nel reflog; i commit sì.

**Verifica.**

- `git fsck --full`: uscita 0, nessun errore. Restano 8 oggetti pendenti, cioè non raggiungibili da un ref, che non sono un danno.
- File tracciati: 347, con il contenuto ricalcolato e confrontato con HEAD, senza fidarsi dell'indice. Nessuna differenza, nessuno mancante, nessun byte nullo. I 5 file vuoti sono `__init__.py`, vuoti anche in HEAD.
- File non tracciati e non ignorati: nessuno.
- File ignorati (`audit-reports/`, `backups/`, `.venv/`, cache): nessun byte nullo sospetto, nessun file di lavoro modificato vicino all'arresto. `pip check` passa. Sui file binari ignorati il controllo è solo su vuoti e code nulle: un danno interno non si vedrebbe.
- Cache: `.lake/build` e le cartelle `__pycache__` fuori da `.venv` cancellate e ricostruite. I 32 artefatti Lean di `lake build` sono identici byte per byte a quelli precedenti, quindi non erano danneggiati. Gli altri 62 file erano di moduli già cancellati dal repo, o degli eseguibili dei driver che i test ricompilano.

**Cosa si è perso.**

- Nel repo, nulla di rilevabile. Non si può escludere una modifica fatta nell'ultimo istante e mai arrivata su disco: non lascia tracce.
- In `backups/`, per un errore di Claude durante la ricostruzione delle cache: la cancellazione dei `__pycache__` ha percorso anche `backups/final-audit-artifacts-20261004-162853` e `backups/signed-transfer`. L'elenco dei `.pyc` cancellati non esiste, quindi il controllo "ogni `.pyc` ha il suo `.py`" **non si può fare file per file**, e nessuna copia di quei `.pyc` è stata trovata: né nel cestino né in `dotgit-backup.tar`, che contiene solo `.git`, né in git. La ricostruzione è indiretta:
  - `final-audit-artifacts`: gli unici due `.py` della cartella ci sono ancora, e accanto ci sono i due `.pyc` copiati fuori da `__pycache__`, non cancellati. Probabilmente non si è perso nulla.
  - `signed-transfer`: conteneva solo `__pycache__`, quindi i suoi `.pyc` **non avevano il `.py` accanto**. I nomi probabili sono quelli dei due file che git aveva lì, `test_node.py.before-signed-transfer-send-20261004-113812.py` e `test_node_to_node.py.before-signed-transfer-send-20261004-113812.py`, rimossi da `ee8b054`. Non sono su disco, ma si leggono da `c225e94`, anche su GitHub, e compilano. Se erano davvero quelli, si è perso solo bytecode rigenerabile. Non è dimostrato.
- In `/tmp`, tutto: gli script di mutazione di 5.1, 5.2 e 5.4, `probe_open_points.py` e lo schizzo `QuorumSketch.lean`, ormai superato. Le mutazioni della 5.3 sono al sicuro in `tests/test_quorum_differential_mutations.py`.

**Prevenzione.** `git config core.fsync committed` è impostato in questo repository, così git forza su disco anche gli oggetti sciolti. Quello che deve durare non va in `/tmp`, compreso lo scratchpad: le sonde del punto aperto 2 ora stanno in `benchmarks/`.

---

# Piano originale (3 novembre, storico)

Quanto segue è il piano prima dell'inizio dei lavori, conservato così com'è: non descrive lo stato attuale. Lo schizzo citato in `/tmp` non serve più, perché i teoremi sono in `formal/lean/PSystem/`.

**Si può fare, ma l'obiettivo va corretto:** così come è scritto, il teorema sarebbe vero anche senza quorum. Non ho toccato il repo durante lo studio. L'unico codice è uno schizzo nello scratchpad, che compila ma ha le prove ancora aperte (`sorry`).

## Tre cose emerse dallo studio

**1. "Nessun nodo onesto esegue due eventi in conflitto" è banale per il singolo nodo.** Il controllo del nonce lo garantisce già, senza firme e senza `n = 3f+1`: per le regole di `CLAUDE.md` non è un risultato. La proprietà vera riguarda due nodi: `u` e `v`, anche diversi, non eseguono mai alternative diverse dello stesso `(sender, nonce)`.

**2. Oggi il fork esiste, e un test lo richiede.** `tests/test_p15_byzantine_safety.py` verifica che dopo la riconciliazione A abbia `bob=8` e B `carol=8`. Il conflitto viene rilevato, ma i nodi restano divergenti. Quindi questo lavoro cambia il comportamento del sistema, non aggiunge solo una prova.

**3. Il lemma di quorum non è la parte rara.** In FastPay è il Lemma A.1, tre righe di prova. Esistono già verifiche meccanizzate di broadcast bizantini, ad esempio [Bythos in Coq](https://ilyasergey.net/assets/pdf/papers/bythos-ccs24.pdf) e [una formalizzazione in Lean 4](https://arxiv.org/html/2407.02167v1). Non ho trovato una verifica meccanizzata di FastPay o Astro, ma la ricerca è stata breve e non basta per dichiarare un primato. Il contributo più raro è il collegamento con `derive` e con il Python (fasi 3-5).

## Come FastPay e Astro garantiscono la proprietà

| | [FastPay](https://arxiv.org/abs/2003.11506) | [Astro](https://arxiv.org/abs/2004.13184) |
|---|---|---|
| **Primitiva** | Broadcast consistente | Broadcast affidabile (Astro I, Bracha) o con ACK firmati (Astro II) |
| **Blocco** | `pending` + `next_sequence`: una sola firma per numero di sequenza | Le repliche corrette non consegnano messaggi diversi per lo stesso numero di sequenza |
| **Prova di esecuzione** | Certificato con 2f+1 firme, trasferibile | READY da 2f+1 repliche (I), COMMIT con 2f+1 ACK (II) |
| **Esecuzione** | Solo se il certificato ha il numero di sequenza atteso e il saldo basta | Attende i pagamenti precedenti e i fondi |
| **Costo se il mittente mente** | L'account può restare bloccato | Può non eseguire nessun pagamento |

Il nucleo è lo stesso: due quorum da 2f+1 su 3f+1 nodi si intersecano in almeno f+1 nodi, quindi in almeno uno onesto, che ha firmato una sola versione. Riprendo il modello di FastPay, perché il certificato trasferibile si adatta bene a `derive`.

## 1. Enunciato finale e ipotesi

**Scelta centrale:** ogni nodo riceve una propria lista arbitraria di input, `inputs : Fin n → List Input`. Il teorema vale per ogni scelta di queste liste, quindi i messaggi possono essere ritardati, persi, duplicati o diversi da nodo a nodo. L'avversario è questo quantificatore, e nessuna ipotesi dice che i nodi vedano gli stessi messaggi.

```lean
structure Cert (n : Nat) (Sig : Type) where
  event : Event
  sigs  : List (Fin n × Sig)

inductive Input (n : Nat) (Sig : Type) where
  | voteRequest (e : Event)
  | certificate (c : Cert n Sig)

structure NodeState (n : Nat) (Sig : Type) where
  votes : List Event
  state : State
  log   : List (Cert n Sig)

def NodeState.executed {n Sig} (st : NodeState n Sig) : List Event :=
  st.log.map Cert.event

-- Blocco di voto: mai due eventi diversi con stesso (sender, nonce) o stesso id
def voteAllowed (votes : List Event) (e : Event) : Bool :=
  votes.all fun e' =>
    e' == e || (!(e'.sender == e.sender && e'.nonce == e.nonce) && e'.id != e.id)

def certValid {n Sig} (verify : Fin n → Event → Sig → Bool) (q : Nat)
    (c : Cert n Sig) : Bool :=
  decide (c.sigs.map Prod.fst).Nodup && decide (q ≤ c.sigs.length) &&
    c.sigs.all fun p => verify p.1 c.event p.2

def step {n Sig} (verify : Fin n → Event → Sig → Bool) (q : Nat) (auth : Event → Bool)
    (st : NodeState n Sig) : Input n Sig → NodeState n Sig
  | .voteRequest e =>
      if auth e && voteAllowed st.votes e
      then { st with votes := e :: st.votes } else st
  | .certificate c =>
      let ids := st.executed.map Event.id
      if certValid verify q c && executableBool st.state c.event &&
          r17ReadyBool ids c.event && !ids.contains c.event.id
      then { st with state := ApplyEvent st.state c.event, log := st.log ++ [c] }
      else st

def runNode {n Sig} (verify : Fin n → Event → Sig → Bool) (q : Nat) (auth : Event → Bool)
    (s₀ : State) (inputs : List (Input n Sig)) : NodeState n Sig :=
  inputs.foldl (step verify q auth) { votes := [], state := s₀, log := [] }

-- Non falsificabilità: è un'ipotesi del teorema, non una proprietà di una definizione
def Unforgeable {n Sig} (verify : Fin n → Event → Sig → Bool) (faulty : List (Fin n))
    (q : Nat) (auth : Fin n → Event → Bool) (s₀ : State)
    (inputs : Fin n → List (Input n Sig)) : Prop :=
  ∀ u, u ∉ faulty → ∀ c, Input.certificate c ∈ inputs u →
    ∀ p, p ∈ c.sigs → p.1 ∉ faulty → verify p.1 c.event p.2 = true →
      c.event ∈ (runNode verify q (auth p.1) s₀ (inputs p.1)).votes

theorem no_double_spend
    {n f : Nat} {Sig : Type}
    (hn : n = 3 * f + 1)
    (faulty : List (Fin n)) (hf : faulty.length ≤ f)
    (verify : Fin n → Event → Sig → Bool)
    (auth : Fin n → Event → Bool)
    (s₀ : State)
    (inputs : Fin n → List (Input n Sig))
    (hsig : Unforgeable verify faulty (2 * f + 1) auth s₀ inputs)
    {u v : Fin n} (hu : u ∉ faulty) (hv : v ∉ faulty)
    {e₁ e₂ : Event}
    (he₁ : e₁ ∈ (runNode verify (2 * f + 1) (auth u) s₀ (inputs u)).executed)
    (he₂ : e₂ ∈ (runNode verify (2 * f + 1) (auth v) s₀ (inputs v)).executed)
    (hsender : e₁.sender = e₂.sender) (hnonce : e₁.nonce = e₂.nonce) :
    e₁ = e₂

-- Collegamento con derive: nessuna ipotesi di quorum
theorem state_is_derive
    {n : Nat} {Sig : Type} (verify : Fin n → Event → Sig → Bool) (q : Nat)
    (auth : Event → Bool) (s₀ : State) (inputs : List (Input n Sig)) :
    derive s₀ (runNode verify q auth s₀ inputs).executed
      = some (runNode verify q auth s₀ inputs).state

-- Niente fork: dopo lo scambio dei log, due nodi onesti hanno lo stesso stato
theorem convergence_after_exchange
    {n f : Nat} {Sig : Type}
    (hn : n = 3 * f + 1)
    (faulty : List (Fin n)) (hf : faulty.length ≤ f)
    (verify : Fin n → Event → Sig → Bool)
    (auth : Fin n → Event → Bool)
    (s₀ : State)
    (inputs : Fin n → List (Input n Sig))
    (hsig : Unforgeable verify faulty (2 * f + 1) auth s₀ inputs)
    {u v : Fin n} (hu : u ∉ faulty) (hv : v ∉ faulty) :
    let run w extra := runNode verify (2 * f + 1) (auth w) s₀ (inputs w ++ extra)
    let logOf w := (run w []).log.map Input.certificate
    (run u (logOf v)).state = (run v (logOf u)).state
```

### Lista completa delle ipotesi

| Ipotesi | Significato | Dove entra nella prova |
|---|---|---|
| `hn` | `n = 3f+1`, comitato fisso | Conteggio dell'intersezione |
| `hf` | Al massimo `f` nodi malevoli in tutta l'esecuzione. Copre anche la corruzione adattiva, se il totale resta ≤ f | Conteggio dell'intersezione |
| `hsig` | Firme non falsificabili | Dalla firma valida al voto reale del nodo onesto |
| `hu`, `hv` | I nodi che eseguono sono onesti | Servono per applicare `hsig` ai loro input |
| Quorum `2f+1` | Parametro passato a `runNode` | Fissa la soglia dei certificati validi |
| `s₀` condiviso | Stesso stato iniziale per tutti: è un'ipotesi per `convergence_after_exchange`, non per la sicurezza | Applicazione di `derive_knowledge_invariant` |

Non ci sono ipotesi sui messaggi visti dai nodi, né vincoli sugli input o sul comportamento dei nodi malevoli. `Unforgeable` non menziona i conflitti. Richiede solo che il voto esista da qualche parte nell'esecuzione, non che preceda la firma: questo è più debole della proprietà crittografica reale, quindi il teorema risulta più forte.

### Due scelte che evitano problemi

- **Niente ipotesi di resistenza alle collisioni:** `voteAllowed` blocca anche gli `id` uguali, quindi l'unicità degli `id` tra eventi certificati diventa un lemma. Serve perché `derive` richiede `id` distinti.
- **Il voto è più permissivo del Python:** il modello non controlla il saldo. Ogni controllo aggiuntivo nel Python restringe i comportamenti possibili, quindi non invalida la sicurezza.

### Cosa ho verificato

- **Typecheck:** l'intero schizzo compila contro la libreria reale.
- **Scenario `n=4`, `f=1`, nodo 0 malevolo, valutato con `#eval`:**
  - un nodo onesto vota solo il primo evento ricevuto;
  - due firme bastano a certificare solo con `q=2`, mentre con `q=3` vengono rifiutate, anche con un firmatario duplicato;
  - con `q=2` il fork è reale: un nodo paga `bob`, l'altro `carol`;
  - una catena ricevuta fuori ordine si completa al nuovo tentativo.
- **Non dimostrato:** i tre teoremi. Per ora li ho controllati solo su carta, compreso l'argomento di convergenza.

Lo schizzo è in `/tmp/claude-1000/-home-paolo-P-System/b0ae272d-bfec-48b0-af4c-d755937ae9c5/scratchpad/QuorumSketch.lean`.

## 2. Cosa resta fuori dal modello

| Area | Limite |
|---|---|
| **Rete** | La sicurezza non assume nulla. La convergenza vale solo *se* i log vengono scambiati: la consegna è una premessa, non un risultato |
| **Tempi** | Nessun orologio né ordine globale tra i nodi |
| **Liveness** | Nessuna garanzia. Un mittente che manda due versioni può non ottenere mai un quorum e bloccare il proprio account |
| **Totalità** | Un certificato può arrivare solo ad alcuni nodi. Il teorema esclude il fork, non il ritardo (l'attacco "partial payments" di Astro) |
| **Crittografia** | Firme idealizzate: nessuna prova su Ed25519 o SHA-256 |
| **Crash** | Un nodo che riparte dimenticando i voti va contato tra i malevoli |
| **Comitato** | Fisso e noto: niente riconfigurazione, rotazione delle chiavi o difesa Sybil |
| **Autenticità** | `auth` è solo una guardia astratta. La sicurezza non dimostra che il mittente abbia autorizzato il pagamento |
| **Conservazione del valore** | Non è un teorema di questo piano |
| **Python** | La corrispondenza con Lean resta EMPIRICAL (test differenziale), non è un refinement dimostrato |
| **Differenze del modello** | `id` numerici invece di SHA-256, `parents` come lista invece che ordinati |

## 3. Modifiche al codice Python

Stato di partenza: `pytest` passa con 458 test e `lake build` passa.

- **`core/attestation.py`, senza nuovi moduli in `core/`:** oggi lo usano solo i suoi test. Aggiungerei `Committee` (che rifiuta `n ≠ 3f+1`), `Vote` e `QuorumCertificate`. Le verifiche sono: firmatari distinti, membri del comitato, soglia `2f+1`.
- **Payload del voto:** tag di dominio, id del comitato, hash dello stato iniziale e `canonical()`. Senza il tag, una firma potrebbe essere riusata in un altro contesto del protocollo.
- **`core/derive.py` e `core/resolver.py`:** nessuna modifica. È il punto del collegamento: `derive` riceve solo eventi certificati.
- **`network/message.py`:** messaggi `VOTE_REQUEST`, `VOTE` e `CERTIFICATE`, con validazione rigorosa dei tipi.
- **`network/node.py`, voto:** controllo del blocco, scrittura durevole e firma devono essere atomici. Oggi `core/` e `network/` non hanno alcuna persistenza, quindi questo requisito è nuovo e necessario per la sicurezza.
- **`network/node.py`, esecuzione:** con un comitato attivo, `receive_signed`, `SIGNED_EVENT_SYNC` e `KNOWLEDGE_RESPONSE` registrano solo conoscenza. `receive()` e `merge_events()` non devono più eseguire eventi. L'esecuzione passa da `receive_certificate`, con un buffer per i certificati non ancora eseguibili.
- **`_rebuild_local_projection`:** con `retained_conflict_ids` lo stato dipende dall'ordine di arrivo. In modalità quorum va sostituito con una funzione dell'insieme dei certificati.
- **Sincronizzazione (`reconciliation_protocol.py`):** deve trasportare anche i certificati.
- **Conflitti:** un'equivocazione senza certificati resta prova registrata con `EquivocationProof`. Due certificati in conflitto significano più di `f` nodi malevoli: il nodo si ferma e segnala, senza scegliere.
- **Identità:** `auth` dipende da `IdentityClaim`, che è registrata localmente, quindi i nodi possono non essere d'accordo su alias e chiave. La sicurezza regge, l'autenticità no. Propongo `sender = identity_id` in modalità quorum.
- **Compatibilità:** 39 file di test toccano questi punti di ingresso. Propongo `committee=None` come modalità storica, documentata come priva di garanzie bizantine.
- **Test:** ogni modifica ha il suo test, incluso un test P15 in modalità quorum che verifica l'assenza del fork. Il test differenziale si estende con un eseguibile Lean e input avversari casuali.

## 4. Fasi e difficoltà

Le righe sono stime, da non prendere come impegni.

| Fase | Contenuto | Righe | Difficoltà | Rischio principale |
|---|---|---|---|---|
| **0** | Decisioni qui sotto, aggiornamento di `CLAUDE.md` e delle etichette | — | Bassa | Scelte di semantica |
| **1** | `Quorum.lean`: definizioni ed esempi | ~120 Lean | Bassa | Modello troppo permissivo o troppo stretto |
| **2** | Lemma di intersezione e `no_double_spend` | 150-250 Lean | Medio-bassa | Conteggio a mano: il progetto non usa Mathlib e `List.Subperm` non è disponibile. Non aggiungerei Mathlib per un solo lemma |
| **2b** | Prove che il teorema non è vuoto: esecuzione reale con equivocazione; fork con `q=2`; fork con `f+1` malevoli | ~100 Lean | Bassa | Prove concrete senza `native_decide` |
| **3** | `state_is_derive` | ~100-150 Lean | Media | Basso: `ValidSequence` e il log crescono entrambi in coda |
| **4** | `convergence_after_exchange` | 300-500 Lean | **Alta** | La fase più incerta: comparabilità per mittente e monotonia del saldo, di complessità simile a `Completeness.lean`. Le definizioni di fase 1 potrebbero dover cambiare |
| **5** | Certificati, voti durevoli e nuova esecuzione nel Python | Grande | **Medio-alta** | Più nel `node.py` di 1225 righe e nella concorrenza che nei certificati |
| **6** | Test differenziale avversario e aggiornamento dei documenti | ~200 + documenti | Media | Il differenziale può rivelare divergenze che obbligano a tornare sul modello |

Etichette previste a fine lavoro: `FORMAL (model)` e `EMPIRICAL (Python)` per la sicurezza. La convergenza resta condizionata allo scambio dei log, e non dichiareremo mai tolleranza bizantina completa né liveness.

## Decisioni da prendere

1. **Accetti che il quorum decida tra alternative in conflitto?** Il nodo onesto vota la prima versione ricevuta, quindi quale versione viene certificata dipende dalla rete, oppure non ne passa nessuna. Questo tocca la regola "nessun vincitore arbitrario". Consiglio di accettare e riformulare così: "nessun nodo sceglie tra alternative; un evento vale solo con il certificato". `derive` continua a dipendere solo dall'insieme degli eventi. Senza questo compromesso, un nodo non può convergere senza consenso.
2. **Accetti un comitato fisso?** È necessario per il teorema, ma il sistema diventa permissioned: "senza consenso" resta vero, l'adesione libera no. Consiglio di accettare per ora e lasciare la riconfigurazione a un lavoro successivo.
3. **Includiamo la fase 4?** È la più costosa, ma è anche il collegamento più forte con la convergenza che già esiste. Senza, `no_double_spend` è quasi una riscrittura del Lemma A.1 di FastPay. Consiglio di includerla.

Dopo la conferma, si parte da fase 0 e fase 1, un commit per modifica logica.

## Fonti

- [FastPay](https://arxiv.org/abs/2003.11506)
- [Astro](https://arxiv.org/abs/2004.13184)
- [Bythos](https://ilyasergey.net/assets/pdf/papers/bythos-ccs24.pdf)
- [Broadcast con fiducia eterogenea in Lean 4](https://arxiv.org/html/2407.02167v1)

## Production readiness, branch `production-readiness`, 2026-11-07

**Fase 1, test dei casi scoperti.** **Modifiche:** sei test nuovi (`test_certified_but_not_executable.py`, `test_pruning_conflict_halt.py`, `test_governance_double_order.py`, `test_stolen_key_two_versions.py`, `test_crash_recovery.py`, `test_readme_end_to_end.py`), il worker di crash esteso a voto/snapshot/chiusura, `docs/DECISIONS.md` e le righe di `docs/CLAIM-TRACEABILITY.md`. Corretto un difetto reale: un certificato per un evento mai eseguibile (importo zero o transfer a sé) veniva trattenuto per sempre e bloccava il nonce del mittente; ora il validatore onesto non vota e il driver scarta il certificato. **Risultati:** 22 passati e 1 xfail nei sei file; `pytest -q -m "not slow"` 2550 passati, 860 deselezionati, 1 xfail; `lake build` 27 job. **Problemi:** il doppio ordine di governance nella stessa epoca resta un blocco noto, coperto da `xfail(strict=True)`; il conflitto sotto snapshot potato resta senza prova di frode; i crash test usano `SIGKILL`, non la perdita di alimentazione. **Aperto:** Fasi 2-7, liveness e refinement.

**Fase 2, liveness condizionata.** **Modifiche:** `docs/LIVENESS-PROPOSAL.md` con proprietà, ipotesi A1-A6, meccanismi già presenti, gap chiuso e ciò che non si promette; `docs/PROOF-SCOPE.md` collega la proposta e ribadisce che non è un teorema; `docs/DECISIONS.md` D-007 esclude timeout e scelta tra alternative. **Risultati:** nessuna nuova regola di protocollo; restano `EMPIRICAL` voto durevole, reinvii limitati, gathering dopo restart, sincronizzazione dei certificati. **Problemi:** mittente che equivoca, parent mancante, fondi insufficienti e governo diviso bloccano ancora. **Aperto:** modello di rete con equità e teorema Lean di liveness.

**Fase 3, sicurezza operativa.** **Modifiche:** `network/audit.py` con log locale `0600` e catena SHA-256; `Service` registra avvio, arresto, chiamate API non autorizzate, limiti di frequenza e ordini di epoca accettati; `tests/test_audit.py` e due test di servizio; aggiornati modello delle minacce, operazioni, decisioni e matrice delle affermazioni. Verificati i controlli già presenti su permessi e cifratura delle chiavi, token, rate limit, metriche e alert. **Risultati:** `tests/test_audit.py` 6 passati, `tests/test_service.py` e `tests/test_hardening.py` 180 passati insieme. **Problemi:** il file di audit è locale: un edit è rilevabile, una cancellazione no; nessun collettore esterno o WORM. Un disco pieno fa fallire la scrittura di audit, che viene registrata come errore. **Aperto:** audit esterni, HSM/KMS, quote per connessione.

## Differenziale B e riavvio, branch `fix-oracolo-riavvio`, 2026-11-10

**Problema.** I commit `cdfc9cd` (7 novembre, store schema 6: il nodo conserva al riavvio gli eventi che sta raccogliendo) e `dba3839` (8 novembre) sono arrivati su `main` con i merge delle PR #5 e #6 del 9 novembre (`a94f4ee`) **senza i differenziali a `PSYSTEM_DIFF_SEEDS=15`** richiesti dalla regola 7. Con 15 seed, `test_quorum_differential_node.py::test_node_matches_runnode[20270007]` divergeva (caso 356, 20 fallimenti su 20): dopo un riavvio Python eseguiva un evento che l'oracolo considerava perso. Bisect da `v1.0.0-rc1`: `cdfc9cd` rompe il test (`TypeError` su `gathering`), `dba3839` ne corregge la firma ma lascia l'oracolo alla vecchia semantica. **Diagnosi:** il riavvio non è nel modello Lean (`Input` = `voteRequest` | `certificate`, nessun buffer); la regola sbagliata era solo nell'oracolo del test. Nessun disaccordo tra nodi onesti è emerso: è il nodo che va oltre l'oracolo.

**Modifiche.** L'oracolo tiene `gathering` come la tabella dello store: aggiunto da un submit con voto dato, tolto quando l'evento viene eseguito (non quando arriva il certificato), ripreso senza voti al riavvio, non ripreso dopo un halt. Il generatore produce un riavvio a metà raccolta: con il generatore precedente nessun seed di default arrivava a questo percorso. Nuove soglie di copertura: "restarts still gathering", "certificates made after a restart". Due mutazioni in `quorum.py`, mancate dal vecchio oracolo e rilevate dal nuovo. Job CI `differentials-15-seeds` su ogni pull request.

**Limite noto: certificato non eseguito e riavvio.** Un evento certificato ma non eseguibile (per esempio importo zero), o in attesa di un parent, resta in `gathering` e il suo certificato vive solo in memoria (`_known`, buffer): lo store salva soltanto i certificati eseguiti. Dopo un riavvio il nodo chiede di nuovo i voti per quell'evento e, se arriva il quorum, manda di nuovo un certificato dello stesso evento. Non c'è conflitto e nessun nodo onesto diverge: il costo è in messaggi. Per lo stesso motivo, dopo un riavvio il nodo non vede più un conflitto con quel certificato. La correzione richiesta (al riavvio non chiedere voti per un evento già certificato nello store) è **rinviata**: un flag su `gathering` (schema 8) richiederebbe una seconda migrazione quando si salveranno i certificati non eseguiti, che servono anche per i conflitti dopo un riavvio. Va fatta in una sola migrazione, che salvi quei certificati con un limite di spazio (sono input della rete) e li ricarichi in `_known`, cambiando di conseguenza l'oracolo del differenziale B.

**Incroci con il riavvio.** Un riavvio era coperto, e così un certificato fatto qui, ma la loro combinazione no. Nuove soglie, con il valore minimo sui 15 seed (soglia 25 in B, 30 in A, 20 in D):
- differenziale B (nodo): "restarts still gathering" 222, "restarts with a certificate waiting" 159, "certificates made after a restart" 30;
- differenziale A (replica): "restart after a snapshot" 1068, "cert executed after a restart from a snapshot" 298;
- differenziale D (epoche, un validatore): "restart during a closure" 28, "restart after a floor" 41.

Con il primo generatore, "certificates made after a restart" scendeva a 18 su alcuni seed: dopo un riavvio i voti sono ora validi al 95% e il riavvio entra nel 75% dei submit.

**Punto cieco strutturale.** Driver, buffer, `gathering` e riavvio del nodo sono confrontati con il modello solo nel differenziale B, che non ha epoche né snapshot. Le chiusure di epoca e gli snapshot sono confrontati con il riavvio solo a livello di replica e store (A e D), senza driver. Quindi riavvio × chiusura e riavvio × snapshot **a livello di nodo** (per esempio `gathering` filtrato per epoca e svuotato con `DELETE FROM gathering WHERE epoch <= ?`, il buffer davanti a uno snapshot potato) restano a zero in tutti i differenziali randomizzati. Li coprono solo test a scenario fisso (`test_quorum_differential_epochs.py`, `test_quorum_differential_processes.py`, `test_quorum_differential_network.py`), non confrontati con Lean. Va esteso il differenziale B a epoche e snapshot.

**Aperto.** Rendere obbligatorio il job `differentials-15-seeds` nella protezione del branch `main`. La release `v1.0.0-rc2` resta sospesa finché i differenziali non sono verdi.
