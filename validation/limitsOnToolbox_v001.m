% The frozen limits (z 2.77, width 0.06) on simulated maps, with the toolbox function itself.
% Same data and splits rule as prototype/limitsTest_v002 (half-width also carries the held-out value's
% error, as s = hypot(se, so)). Simulated maps only. Also: the toolbox against the prototype, case by case.
addpath('../toolbox','../prototype'); S=load('../../../PowerLawSimulationPreReg/results/tempoFoldSweepC_v001.mat','R');
Rr=S.R(S.R.sigma>0&~S.R.lengthExcluded,:); Rr.key=Rr.block+"|"+Rr.dataset+"|"+string(Rr.alpha)+"|"+string(Rr.sigma)+"|"+string(Rr.f0);
K=unique(Rr.key,'stable'); rng(20261130); ans_=0; tot=0; con=0; big=0; dst=0; dx=0; nb=0;
for k=1:numel(K), c=sortrows(Rr(Rr.key==K(k),:),'betaGen'); bg=c.betaGen';
 for p=1:6, A=cell2mat(cellfun(@(q)q(:,p),c.betaRec','UniformOutput',false));
  for sp=1:3, r=randperm(200); [y,se]=curveFromReplicates(A(r(1:100),:)); [ob,so]=curveFromReplicates(A(r(101:200),:)); ix=unique([1:2:46 46]);
   for j=1:46, s=hypot(se(ix),so(j)); q=invertCurve(bg(ix),y(ix),ob(j),SE=s,MaxWidth=.06);
    [e,lo,hi,st]=setInversion_v001(bg(ix),y(ix),s,ob(j),2.77,.06); tot=tot+1;
    dst=dst+(q.status~=st); if q.status=="ok"&&st=="ok", nb=nb+1; dx=max(dx,abs(q.x-e)); end
    if q.status=="ok", ans_=ans_+1; con=con+(bg(j)>=q.lo-1e-9&&bg(j)<=q.hi+1e-9); big=big+(abs(q.x-bg(j))>.03); end
   end, end, end, end
fprintf('all values (unique and ambiguous): answered %.3f, contain %.4f, err>0.03 %.5f (n=%d)\n',ans_/tot,con/ans_,big/ans_,tot);
fprintf('toolbox vs prototype: status differs %d of %d; largest difference in x among both ok %.2g (n=%d)\n',dst,tot,dx,nb);
