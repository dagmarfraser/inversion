% What the interval covers. Simulated maps only (sweep C). Observed value = ONE held-out draw (as a real trial is),
% map = median of the other 199. Interval from (a) the map's SE only, (b) SE and the SD of one draw together
% (classical calibration / test inversion). z 1.96 and 2.77, 23 nodes. Containment, width, and share narrower than 0.06.
addpath('../toolbox'); S=load('../../../PowerLawSimulationPreReg/results/tempoFoldSweepC_v001.mat','R');
Rr=S.R(S.R.sigma>0&~S.R.lengthExcluded,:); Rr.key=Rr.block+"|"+Rr.dataset+"|"+string(Rr.alpha)+"|"+string(Rr.sigma)+"|"+string(Rr.f0);
K=unique(Rr.key,'stable'); rng(1); ix=unique([1:2:46 46]); Z=[1.96 2.77]; O=struct('b',{},'f',{},'m',{},'z',{},'st',{},'in',{},'w',{},'sd',{});
for k=1:numel(K), c=sortrows(Rr(Rr.key==K(k),:),'betaGen'); bg=c.betaGen'; f=c.f0(1); b=c.block(1);
 for p=1:6, A=cell2mat(cellfun(@(q)q(:,p),c.betaRec','UniformOutput',false));
  for j=4:43, r=randi(200); o=A(r,j); if ~isfinite(o), continue, end
   B=A; B(r,:)=[]; [y,se]=curveFromReplicates(B); sd=std(B,0,1,'omitnan');
   for m=1:2, s=se; if m==2, s=hypot(se,sd); end
    for z=1:2, q=invertCurve(bg(ix),y(ix),o,SE=s(ix),Z=Z(z));
     O(end+1)=struct('b',b,'f',f,'m',m,'z',Z(z),'st',q.status,'in',bg(j)>=q.lo-1e-9&&bg(j)<=q.hi+1e-9,'w',q.hi-q.lo,'sd',sd(j)); end, end %#ok<SAGROW>
  end, end, end
T=struct2table(O); fprintf('SD of one draw: median %.4f (5-95%% %.4f to %.4f); registered criterion 0.0108\n',median(T.sd),prctile(T.sd,5),prctile(T.sd,95));
nm={'map error only','map + one-draw error'};
for m=1:2, for z=Z, q=T(T.m==m&T.z==z,:); a=q.st=="ok"; fprintf('%-21s z %.2f: single interval %.3f, multiple %.3f, outside %.3f | contains truth %.3f | width median %.4f, 95%% %.4f | width<=0.06: %.3f of single\n',nm{m},z,mean(a),mean(q.st=="multiple"),mean(q.st=="outside"),mean(q.in(a)),median(q.w(a)),prctile(q.w(a),95),mean(q.w(a)<=.06)); end, end
fprintf('by tempo (block C), map + one-draw error, z 1.96: share answered with width<=0.06\n');
for f=unique(T.f)', q=T(T.m==2&T.z==1.96&T.b=="C"&T.f==f,:); if height(q), fprintf('  f0 %.2f: %.3f (median width %.3f)\n',f,mean(q.st=="ok"&q.w<=.06),median(q.w(q.st=="ok"))); end, end
