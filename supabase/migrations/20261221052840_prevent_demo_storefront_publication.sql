begin;
-- حتى اعتماد اسم الصنف لاحقاً لا يحول سعر التدريب أو مخزونه إلى عرض تجاري.
alter table greencare.products add constraint demo_inventory_not_published
 check(demo_scenario is null or listing_status<>'published');
comment on column greencare.products.demo_scenario is 'Synthetic development inventory marker; permanent publication is prohibited.';
commit;
