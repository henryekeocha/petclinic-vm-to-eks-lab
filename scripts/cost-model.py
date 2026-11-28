#!/usr/bin/env python3
"""Reproducible cost model for the PetClinic VM->EKS lab (us-east-1, on-demand).
Prices are from the AWS Price List bulk API snapshots listed in docs/pricing-snapshots/SOURCES.md.
Pure stdlib. Run:  python3 scripts/cost-model.py
"""
HRS_MONTH = 730
P = dict(
    eks_cp=0.10,            # AmazonEKS USE1-AmazonEKS-Hours:perCluster
    t3_small=0.0208, t3_medium=0.0416, t3_large=0.0832,
    nat_hr=0.045, ipv4_hr=0.005,
    alb_hr=0.0225, lcu_hr=0.008,
    gp3_gb_mo=0.08,
    rds_t4g_micro=0.016, rds_gp3_gb_mo=0.115,
    nat_gb=0.045, ecr_gb_mo=0.10,
)
ebs_vms_gb, ebs_nodes_gb, rds_gb = 20+20+20+30, 2*30, 20

def ebs(gb): return gb * P['gp3_gb_mo'] / HRS_MONTH
nat   = P['nat_hr'] + P['ipv4_hr']
alb   = P['alb_hr'] + 2*P['ipv4_hr'] + 1*P['lcu_hr']      # 2 AZ public IPv4 + ~1 LCU
vms   = 2*P['t3_small'] + 2*P['t3_medium'] + ebs(ebs_vms_gb)
eks   = P['eks_cp'] + 2*P['t3_large'] + ebs(ebs_nodes_gb)
rds   = P['rds_t4g_micro'] + rds_gb*P['rds_gp3_gb_mo']/HRS_MONTH
MODE = {
  'L (legacy VMs + NAT + ALB)':      nat + alb + vms,
  'E (EKS + nodes + NAT)':           nat + eks,
  'F (legacy + EKS + ALB + RDS)':    nat + alb + vms + eks + rds,
}
L, E, F = list(MODE.values())

# hours up per session: (A phases1-2 mode L, B phases3-4 mode E, C phases5-6 mode F, D phases7-8 mode F, extra F hours)
SCEN = {
 'Low':      dict(A=3, B=4, C=4.5, D=4.5, extraF=0,  nat_gb=8,  ecr_months=0.5, ecr_gb=2.5, cpu_credit=0,  misc=0.50),
 'Expected': dict(A=4, B=5, C=6,   D=6,   extraF=12, nat_gb=15, ecr_months=1.0, ecr_gb=3.0, cpu_credit=1,  misc=1.00),
 'High':     dict(A=6, B=8, C=9,   D=9,   extraF=38, nat_gb=40, ecr_months=1.5, ecr_gb=4.0, cpu_credit=4,  misc=2.00),
}
# extraF: Low none; Expected = 1 full dry run (8h) + 4h retakes; High = 2 dry runs (16h) + 8h retakes + 14h forgotten overnight
def total(s):
    c = {}
    c['Env A (L)'] = s['A']*L; c['Env B (E)'] = s['B']*E
    c['Env C (F)'] = s['C']*F; c['Env D (F)'] = s['D']*F; c['Dry-runs/retakes/forgotten (F)'] = s['extraF']*F
    c['NAT data processing'] = s['nat_gb']*P['nat_gb']
    c['ECR storage'] = s['ecr_gb']*P['ecr_gb_mo']*s['ecr_months']
    c['T3 unlimited CPU credits (allowance)'] = s['cpu_credit']
    c['S3/SSM/data-out/misc allowance'] = s['misc']
    return c
if __name__ == '__main__':
    print('Hourly run-rates ($/hr):')
    for k,v in MODE.items(): print(f'  {k:34s} {v:.4f}')
    print(f'  parts: NAT {nat:.4f} ALB {alb:.4f} legacy VMs+EBS {vms:.4f} EKS+nodes+EBS {eks:.4f} RDS {rds:.4f}')
    for name,s in SCEN.items():
        c = total(s); sub = sum(c.values())
        print(f'\n{name}: subtotal ${sub:.2f}; +20% contingency => ${sub*1.2:.2f}')
        for k,v in c.items(): print(f'   {k:40s} ${v:6.2f}')
