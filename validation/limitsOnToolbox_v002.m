% Re-run of the spec's test AS WRITTEN (map error only) and as corrected, with the exact toolbox,
% on 23 and 46 nodes, by block; against the prototype's 1501-point grid (step 0.0005).
addpath('../toolbox','../prototype'); S=load('../../../PowerLawSimulationPreReg/results/tempoFoldSweepC_v001.mat','R');
Rr=S.R(S.R.sigma>0&~S.R.lengthExcluded,:); Rr.key=Rr.block+"|"+Rr.dataset+"|"+string(Rr.alpha)+"|"+string(Rr.sigma)+"|"+string(Rr.f0);
K=unique(Rr.key,'stable'); rng(20261130); T=zeros(2,2,2,3,2); wdt=[]; L=zeros(numel(K),6,2);  % grid, test, method, [ans con big], block
for k=1:numel(K), c=sortrows(Rr(Rr.key==K(k),:),'betaGen'); bg=c.betaGen'; b=1+startsWith(K(k),"D");
 for p=1:6, A=cell2mat(cellfun(@(q)q(:,p),c.betaRec','UniformOutput',false));
  for sp=1:3, r=randperm(200); [y,se]=curveFromReplicates(A(r(1:100),:)); [ob,so]=curveFromReplicates(A(r(101:200),:));
   for g=1:2, if g==1, ix=unique([1:2:46 46]); else, ix=1:46; end
    for j=1:46, for t=1:2, s=se(ix); if t==2, s=hypot(s,so(j)); end
     q=invertCurve(bg(ix),y(ix),ob(j),SE=s,MaxWidth=.06); [e,lo,hi]=setInversion_v001(bg(ix),y(ix),s,ob(j),2.77,.06);
     if q.status=="ok", in=bg(j)>=q.lo-1e-9&&bg(j)<=q.hi+1e-9; T(g,t,1,:,b)=squeeze(T(g,t,1,:,b))+[1;in;abs(q.x-bg(j))>.03];
      if g==1&&t==1, wdt(end+1)=q.hi-q.lo; end, if g==1&&t==2, L(k,p,:)=squeeze(L(k,p,:))+[1;in]; end, end %#ok<SAGROW>
     if isfinite(e), in=bg(j)>=lo-1e-9&&bg(j)<=hi+1e-9; T(g,t,2,:,b)=squeeze(T(g,t,2,:,b))+[1;in;abs(e-bg(j))>.03]; end
    end, end, end, end, end, end
nm={'as written','corrected'}; me={'toolbox','prototype'}; gr=[23 46];
for g=1:2, for t=1:2, for m=1:2, x=squeeze(T(g,t,m,:,:)); a=sum(x,2); fprintf('%d nodes %-10s %-9s contain %.4f (C %.4f D %.4f) err>.03 %.5f n=%d\n',gr(g),nm{t},me{m},a(2)/a(1),x(2,1)/x(1,1),x(2,2)/x(1,2),a(3)/a(1),a(1)); end, end, end
fprintf('interval width (as written, 23 nodes): 5%% %.4f median %.4f; prototype grid step %.4f\n',prctile(wdt,5),median(wdt),.75/1500);
z=L(:,:,2)./L(:,:,1); fprintf('lowest condition-pipeline containment, corrected, 23 nodes, toolbox: %.3f\n',min(z(L(:,:,1)>=30)));
