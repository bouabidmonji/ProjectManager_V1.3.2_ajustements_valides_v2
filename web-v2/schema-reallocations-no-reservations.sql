-- MUNIPILOT — Alignement du registre sur la règle sans réservation permanente ni attente de PV
-- À exécuter une seule fois après le déploiement du code correspondant.
-- Les lots pending_pv historiques n'ont jamais été validés : ils sont conservés dans l'historique et marqués annulés.

BEGIN;

UPDATE reallocation_batches
SET status='cancelled'
WHERE status='pending_pv';

UPDATE project_residual_sources s
SET available_amount=0,status='exhausted',decision='available',release_reason='no_adjudication_residual',released_at=COALESCE(s.released_at,now()),updated_at=now()
FROM projects p
WHERE p.id=s.project_id AND s.source_type='adjudication'
  AND COALESCE(p.initial_cost,0)<=COALESCE(p.awarded_amount,0);

UPDATE project_residual_sources s
SET available_amount=GREATEST(
      s.source_amount
      - CASE WHEN s.source_type='adjudication' THEN COALESCE(p.adjudication_residual_used,0) ELSE 0 END
      - COALESCE((SELECT SUM(x.amount) FROM (SELECT a.amount FROM reallocation_allocations a JOIN reallocation_batches b ON b.id=a.batch_id WHERE a.source_id=s.id AND b.status='validated' UNION ALL SELECT bs.amount FROM reallocation_batch_sources bs JOIN reallocation_batches b ON b.id=bs.batch_id WHERE bs.source_id=s.id AND b.status='validated') x),0),
      0
    ),
    status=CASE WHEN GREATEST(s.source_amount - CASE WHEN s.source_type='adjudication' THEN COALESCE(p.adjudication_residual_used,0) ELSE 0 END - COALESCE((SELECT SUM(x.amount) FROM (SELECT a.amount FROM reallocation_allocations a JOIN reallocation_batches b ON b.id=a.batch_id WHERE a.source_id=s.id AND b.status='validated' UNION ALL SELECT bs.amount FROM reallocation_batch_sources bs JOIN reallocation_batches b ON b.id=bs.batch_id WHERE bs.source_id=s.id AND b.status='validated') x),0),0)<=0 AND COALESCE((SELECT SUM(x.amount) FROM (SELECT a.amount FROM reallocation_allocations a JOIN reallocation_batches b ON b.id=a.batch_id WHERE a.source_id=s.id AND b.status='validated' UNION ALL SELECT bs.amount FROM reallocation_batch_sources bs JOIN reallocation_batches b ON b.id=bs.batch_id WHERE bs.source_id=s.id AND b.status='validated') x),0)>0 THEN 'reallocated' WHEN GREATEST(s.source_amount - CASE WHEN s.source_type='adjudication' THEN COALESCE(p.adjudication_residual_used,0) ELSE 0 END - COALESCE((SELECT SUM(x.amount) FROM (SELECT a.amount FROM reallocation_allocations a JOIN reallocation_batches b ON b.id=a.batch_id WHERE a.source_id=s.id AND b.status='validated' UNION ALL SELECT bs.amount FROM reallocation_batch_sources bs JOIN reallocation_batches b ON b.id=bs.batch_id WHERE bs.source_id=s.id AND b.status='validated') x),0),0)<=0 THEN 'exhausted' WHEN COALESCE((SELECT SUM(x.amount) FROM (SELECT a.amount FROM reallocation_allocations a JOIN reallocation_batches b ON b.id=a.batch_id WHERE a.source_id=s.id AND b.status='validated' UNION ALL SELECT bs.amount FROM reallocation_batch_sources bs JOIN reallocation_batches b ON b.id=bs.batch_id WHERE bs.source_id=s.id AND b.status='validated') x),0)>0 THEN 'partially_reallocated' ELSE 'available' END,
    decision='available',
    release_reason=CASE
      WHEN s.status='reserved' THEN 'legacy_reservation_removed'
      ELSE COALESCE(s.release_reason,'residual_available')
    END,
    released_at=COALESCE(s.released_at,now()),
    updated_at=now()
FROM projects p

WHERE p.id=s.project_id AND (s.source_type<>'contract_settlement' OR s.status<>'exhausted') AND (s.source_type<>'adjudication' OR COALESCE(p.initial_cost,0)>COALESCE(p.awarded_amount,0));

COMMENT ON TABLE reallocation_batches IS 'Lots de réaffectation validés en une seule opération. Le PV préalable est obligatoire uniquement lorsque les montants agrégés par chapitre et sous-paragraphe changent.';

COMMIT;
