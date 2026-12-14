-- Curated demonstration report. Run only on the accepted Apple case after a backup.
BEGIN;
DO $$ BEGIN
  IF (SELECT count(*) FROM reports WHERE id = 'rep_01M9D85EYB42G3R8Y45RBB4BSF'
      AND investigation_id = 'inv_01M9D7Y75AQEYX98BNMFK68A0G') <> 1 THEN
    RAISE EXCEPTION 'Apple demo report not found';
  END IF;
END $$;

UPDATE claims SET text = '演示材料中的 Apple 支持页摘要写明，中国大陆购买的支持设备目前无法使用 Apple Intelligence。此条只记录页面口径，未做设备实测。'
WHERE id = 'cl_01M9D85EYRM78A6H56Z9PHT9WT' AND report_id = 'rep_01M9D85EYB42G3R8Y45RBB4BSF';
DELETE FROM evidence_links WHERE claim_id = 'cl_01M9D85EYRM78A6H56Z9PHT9WT';
INSERT INTO evidence_links (claim_id, evidence_id, relation)
VALUES ('cl_01M9D85EYRM78A6H56Z9PHT9WT', 'ev_01M9D7YB8Q3T9WZD9V72T8GKVA', '直接依据')
ON CONFLICT DO NOTHING;

INSERT INTO claims (id, report_id, seq, text, nature, confidence, created_at, source_claim_id, claim_status)
VALUES
('cl_demo_apple_transcript', 'rep_01M9D85EYB42G3R8Y45RBB4BSF', 2, '演示材料中的 WWDC25 官方字幕在 61–68 秒描述端侧与离线运行，在约 207 秒提示端侧模型不面向世界知识或高级推理。这里核对的是历史表述。', 'fact', 0.90, now(), 'evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c02', 'verified'),
('cl_demo_apple_framework', 'rep_01M9D85EYB42G3R8Y45RBB4BSF', 3, '演示材料中的 Foundation Models 框架说明同时提到设备端模型与 Private Cloud Compute。两种模型路径的能力与使用条件需要分别判断。', 'fact', 0.88, now(), 'evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c03', 'verified'),
('cl_demo_apple_support', 'rep_01M9D85EYB42G3R8Y45RBB4BSF', 4, '演示材料中的 Apple 支持页列出了设备与系统要求。该页面反映其记录时的条件，不能倒推 WWDC25 发布时的可用范围。', 'fact', 0.86, now(), 'evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c04', 'verified'),
('cl_demo_apple_availability', 'rep_01M9D85EYB42G3R8Y45RBB4BSF', 5, '演示材料中的开发者文档列出了 SystemLanguageModel.availability 的平台 API 起始版本。API 文档不等于指定设备、地区和账号的实测结果。', 'fact', 0.86, now(), 'evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c09', 'verified')
ON CONFLICT (id) DO NOTHING;

INSERT INTO evidence_links (claim_id, evidence_id, relation) VALUES
('cl_demo_apple_transcript', 'ev_01M9D7YB7WW1C2Y3SBBCD2HDC4', '直接依据'),
('cl_demo_apple_framework', 'ev_01M9D7YB8C0MYGR9HSHKJRMF6S', '直接依据'),
('cl_demo_apple_support', 'ev_01M9D7YB8Q3T9WZD9V72T8GKVA', '直接依据'),
('cl_demo_apple_availability', 'ev_01M9D7YB9N8VCWQ82PN0P0C9Q2', '直接依据')
ON CONFLICT DO NOTHING;

UPDATE reports r SET
  title = '【演示改编】Apple WWDC25 端侧与离线能力的历史表述及试用前核查',
  summary = '演示版聚焦历史表述与当前试用条件的区别。5 条材料记载已关联专属证据；8 项与试用决策相关的问题继续保留待核。设备、地区和账号的实际可用性仍未知。',
  pending_findings = (SELECT coalesce(jsonb_agg(p.value ORDER BY p.ordinality), '[]'::jsonb)
    FROM jsonb_array_elements(r.pending_findings) WITH ORDINALITY AS p(value, ordinality)
    WHERE split_part(p.value->>'source_claim_id', ':', 2) IN ('c08','c12','c14','c15','c16','c18','c19','c20')),
  conclusions = (SELECT jsonb_agg(
    CASE WHEN c.value->>'selected' = 'true' THEN c.value || jsonb_build_object(
      'label', '历史表述有据可查，当前试用仍需核验',
      'current_judgment', '演示版已将 5 条材料记载关联到专属证据。2025 年演讲与文档可以说明其历史口径，当前设备、地区和账号的可用性还须实测。',
      'basis', jsonb_build_array('WWDC25 字幕记录了端侧与离线能力的历史表述。','框架文档区分设备端与服务器路径。','支持页与 API 文档分别列出使用条件及接口要求。'),
      'gaps', jsonb_build_array('指定设备、系统、地区和账号尚未实测。','中国大陆后续进展与版本变更尚未核定。','第三方基准方法不能代替实际结果。'),
      'supporting_claim_ids', jsonb_build_array('evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c02','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c03','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c04','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c05','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c09'),
      'pending_claim_ids', jsonb_build_array('evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c15','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c16','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c18'),
      'next_steps', jsonb_build_array('记录设备、系统版本、地区与账号，再读取 availability。','补查中国大陆官方进展与独立实测。'))
    ELSE c.value || jsonb_build_object(
      'supporting_claim_ids', CASE WHEN c.value->>'hypothesis_id' LIKE '%:h1' THEN jsonb_build_array('evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c02') ELSE jsonb_build_array('evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c02','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c03') END,
      'pending_claim_ids', CASE WHEN c.value->>'hypothesis_id' LIKE '%:h1' THEN jsonb_build_array('evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c14','evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c20') ELSE jsonb_build_array('evt_inv_01M9D7Y75AQEYX98BNMFK68A0G:c19') END,
      'current_judgment', '演示版保留该备选解释；历史材料已定位，仍不足以确认当前设备可用性或服务器路径条件。') END ORDER BY c.ordinality)
    FROM jsonb_array_elements(r.conclusions) WITH ORDINALITY AS c(value, ordinality)),
  process_notes = coalesce(r.process_notes, '[]'::jsonb) || jsonb_build_array(jsonb_build_object(
    'source_claim_id', 'demo-curation',
    'text', '演示改编说明：本页仅选取与端侧/离线能力及试用决策相关的 5 条有据材料和 8 项待核问题。其余历史候选线索不在本页展示。新增事实表示已定位到给定材料，不表示当前设备实测或独立来源证实。')),
  updated_at = now()
WHERE r.id = 'rep_01M9D85EYB42G3R8Y45RBB4BSF'
  AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(coalesce(r.process_notes, '[]'::jsonb)) AS n(value)
                  WHERE n.value->>'source_claim_id' = 'demo-curation');
DO $$ BEGIN
  IF (SELECT count(*) FROM claims WHERE report_id = 'rep_01M9D85EYB42G3R8Y45RBB4BSF') <> 5 OR
     (SELECT jsonb_array_length(pending_findings) FROM reports WHERE id = 'rep_01M9D85EYB42G3R8Y45RBB4BSF') <> 8 THEN
    RAISE EXCEPTION 'Apple demo curation counts incorrect';
  END IF;
END $$;
-- This reviewed multi-frame submission is visible with the source clip and other submissions.
-- Keep sample_kind=controlled_test so the UI continues to identify the modified footage.
UPDATE media_reviews
SET result = jsonb_set(result, '{presentation_group}', '"source"'::jsonb, true)
WHERE id = 'med_01M9DZ489S5BZTAAZZS90ZQVWS'
  AND report_id = 'rep_01M9D85EYB42G3R8Y45RBB4BSF'
  AND result->>'sample_kind' = 'controlled_test';
COMMIT;
