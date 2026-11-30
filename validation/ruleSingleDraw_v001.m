% The superseding rule on simulated maps: SE = hypot(se, SD of one draw), Z 1.96, MaxWidth 0.06, 23 nodes.
% Observation = one held-out draw. Containment AFTER selecting on width (selection can bias), ambiguous truths
% (true median curve revisits the value, beyond 2 SE, more than 0.03 away) and by tempo. Simulated maps only.
addpath('../toolbox'); S=load('../../../PowerLawSimulationPreReg/results/tempoFoldSweepC_v001.mat','R','LABELS');
Rr=S.R(S.R.sigma>0&~S.R.lengthExcluded,:); Rr.key=Rr.block+"|"+Rr.dataset+"|"+string(Rr.alpha)+"|"+string(Rr.sigma)+"|"+string(Rr.f0);
K=unique(Rr.key,'stable'); rng(20261130); ix=unique([1:2:46 46]); O=[];
for k=1:numel(K), c=sortrows(Rr(Rr.key==K(k),:),'betaGen'); bg=c.betaGen';
 for p=1:6, A=cell2mat(cellfun(@(q)q(:,p),c.betaRec','UniformOutput',false)); full=median(A,1,'omitnan'); sf=1.2533*std(A,0,1,'omitnan')./sqrt(sum(isfinite(A)));
  for j=1:46
   d=full-full(j); g=(d>2*hypot(sf,sf(j)))-(d<-2*hypot(sf,sf(j))); for i=2:46, if g(i)==0, g(i)=g(i-1); end, end, for i=45:-1:1, if g(i)==0, g(i)=g(i+1); end, end
   x=find(g(1:end-1).*g(2:end)<0); amb=any(abs((bg(x)+bg(x+1))/2-bg(j))>.03+1/60);
   for sp=1:10, r=randi(200); o=A(r,j); if ~isfinite(o), continue, end
    B=A; B(r,:)=[]; [y,se]=curveFromReplicates(B(:,ix)); sd=std(B(:,ix),0,1,'omitnan'); q=invertCurve(bg(ix),y,o,SE=hypot(se,sd),Z=1.96,MaxWidth=.06);
    O(end+1,:)=[k p j amb strcmp(q.status,"ok") strcmp(q.status,"multiple") strcmp(q.status,"imprecise") strcmp(q.status,"outside") (bg(j)>=q.lo-1e-9&&bg(j)<=q.hi+1e-9) abs(q.x-bg(j)) startsWith(K(k),"C") c.f0(1)]; %#ok<SAGROW>
   end, end, end, end
pr=@(n,m) fprintf('%-28s n=%6d answered %.3f multiple %.3f imprecise %.3f outside %.3f | of answered: contains %.4f, error>0.03 %.4f\n',n,sum(m),mean(O(m,5)),mean(O(m,6)),mean(O(m,7)),mean(O(m,8)),mean(O(m&O(:,5)==1,9)),mean(O(m&O(:,5)==1,10)>.03));
u=O(:,4)==0; pr('unique, all',u); pr('unique, interior beta',u&O(:,3)>3&O(:,3)<44); pr('ambiguous',~u); pr('block C unique',u&O(:,11)==1); pr('block D unique',u&O(:,11)==0);
for f=unique(O(:,12))', pr(sprintf('unique, f0 %.2f (block C)',f),u&O(:,11)==1&O(:,12)==f); end
for p=1:6, pr("unique, "+S.LABELS(p),u&O(:,2)==p); end
c=[]; for k=1:numel(K), for p=1:6, m=u&O(:,1)==k&O(:,2)==p&O(:,5)==1; if sum(m)>=100, c(end+1)=mean(O(m,9)); end, end, end %#ok<SAGROW>
fprintf('containment by condition and pipeline (>=100 answered): min %.3f, 5%% %.3f, median %.3f (%d cells)\n',min(c),prctile(c,5),median(c),numel(c));
