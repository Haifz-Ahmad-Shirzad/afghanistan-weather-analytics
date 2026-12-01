import {useState,useEffect} from 'react';
import {createRoot} from 'react-dom/client';
import {Moon,Sun,Database,CalendarDays,Info,RefreshCw,TriangleAlert} from 'lucide-react';
import {Sidebar,groups} from './Sidebar';
import {Chart} from './Chart';
import {FilterPanel,KPIGrid,Ranking,Quality,ExportPanel,emptyFilters,metrics,seasons} from './DashboardParts';
import type {Metric,Filters} from './DashboardParts';
import {useAnalytics} from './useAnalytics';
import './style.css';
const pages=groups.flatMap(g=>g.items);
const readPage=()=>pages.find(p=>p.id===location.hash.slice(1))?.id??'overview';
const measurePages=['temperature','humidity','rainfall','wind','pressure'];
function App(){
const [page,setPage]=useState(readPage);
useEffect(()=>{const change=()=>{setPage(readPage());window.scrollTo(0,0)};window.addEventListener('hashchange',change);return()=>window.removeEventListener('hashchange',change)},[]);
const pageMetric=measurePages.includes(page)?page as Metric:page==='events'?'events':null;
const staticPage=['warehouse','about','conditions'].includes(page);

const [collapsed,setCollapsed]=useState(false),[dark,setDark]=useState(()=>localStorage.getItem('weather-theme')==='dark'),[filters,setFilters]=useState<Filters>(emptyFilters),[metric,setMetric]=useState<Metric>('temperature'),[retry,setRetry]=useState(0);
const {meta,data,error,metaError,loading}=useAnalytics(filters,retry);
const selected=pageMetric??metric;
const m=metrics.find(x=>x.key===selected)!;
const ordered=[...(data?.seasonal??[])].sort((a,b)=>seasons.indexOf(a.season)-seasons.indexOf(b.season));
return <div className={'app '+(dark?'dark ':'')+(collapsed?'collapsed':'')}><Sidebar collapsed={collapsed} onToggle={()=>setCollapsed(v=>!v)} page={page}/><main className="min-w-0 w-full"><header className="flex flex-wrap items-center justify-between gap-3 mb-6"><div><p className="muted text-xs font-semibold uppercase tracking-widest">Analytics workspace / {pages.find(p=>p.id===page)?.label}</p><h1>{page==='overview'?'Weather intelligence':pages.find(p=>p.id===page)?.label}</h1><p className="muted text-sm">Afghanistan · Historical weather patterns and extreme events</p></div><button className="button" onClick={()=>{localStorage.setItem('weather-theme',dark?'light':'dark');setDark(!dark)}}>{dark?<Sun size={18}/>:<Moon size={18}/>} {dark?'Light':'Dark'} mode</button></header>
{page==='overview'&&<section className="hero mb-5"><div className="flex flex-wrap items-center gap-2 text-xs font-semibold"><CalendarDays size={16}/> 2021–2025 <span>·</span> <Database size={16}/> Historical analytics</div><h2 className="mt-3 text-2xl font-semibold">Explore Afghanistan's weather</h2><p className="mt-2 text-sm max-w-xl">Compare regional measurements, seasonal patterns and extreme events across the selected dataset.</p></section>}
<div className="notice flex items-start gap-3 mb-5"><Info size={19} className="shrink-0"/><span>{data?.mode==='warehouse_export'?'Synthetic warehouse export — not official meteorological observations.':data?.mode==='demo'?'Illustrative demo dataset — not verified warehouse results.':'Dataset status will appear when the analytics service responds.'}</span></div>
{!staticPage&&<FilterPanel filters={filters} change={(key,value)=>setFilters(f=>({...f,[key]:value}))} meta={meta} metric={selected} setMetric={v=>{setMetric(v);if(pageMetric)location.hash='rankings'}} reset={()=>{setFilters(emptyFilters);setMetric('temperature')}}/>}
{!staticPage&&(error||metaError)&&<section role="alert" className="panel error mt-5 flex flex-wrap items-center gap-3"><TriangleAlert size={20}/><div className="flex-1"><h2>Unable to load analytics</h2><p className="text-sm">{error||metaError}</p></div><button className="button" onClick={()=>setRetry(n=>n+1)}><RefreshCw size={16}/> Retry</button></section>}
{!staticPage&&loading&&<section role="status" className="mt-5"><p className="muted text-sm mb-3">Connecting to analytics service…</p><div className="grid grid-cols-2 lg:grid-cols-3 gap-3">{Array.from({length:9},(_,i)=><div key={i} className="panel skeleton h-32"/>)}</div></section>}
{staticPage&&<section className="panel mt-5">{page==='warehouse'?<><h2>Medallion architecture</h2><div className="grid gap-3 mt-4">{[['OLTP','Operational weather records'],['Bronze','Preserve source records'],['Silver','Clean, validate and deduplicate'],['Gold','Dimensional weather warehouse'],['Data marts','Five weather measures'],['Visualization','Daily station aggregates and API']].map(([name,desc])=><article className="panel" key={name}><strong>{name}</strong><p className="muted text-sm">{desc}</p></article>)}</div></>:page==='about'?<><h2>Weather Pattern Mining and Extreme Weather Analysis in Afghanistan</h2><p className="mt-3">Academic DWDM project using synthetic historical weather observations from 2021–2025. The platform explores weather patterns, regional comparisons and extreme events. It is not a forecasting or official meteorological service.</p></>:<><h2>Weather condition analysis</h2><p className="muted mt-3">Condition frequency requires an additional warehouse export and API endpoint. No condition results are available yet.</p></>}</section>}
{!staticPage&&data&&<div className="grid gap-5 mt-6">
{page==='overview'&&<><h2 className="section-title">Key indicators</h2><KPIGrid summary={data.summary}/></>}
{data.summary.observations===0?<section className="panel">No observations match the selected filters.</section>:<>
{(page==='overview'||pageMetric)&&<section><h2 className="section-title">{m.label} trends</h2><div className="grid xl:grid-cols-2 gap-4"><Chart title={m.label+' by month'} labels={data.monthly.map(x=>x.month)} values={data.monthly.map(x=>x[selected])} dark={dark} metric={selected}/><Chart title={m.label+' by season'} labels={ordered.map(x=>x.season)} values={ordered.map(x=>x[selected])} dark={dark} metric={selected} bar/></div></section>}
{(page==='overview'||page==='geography'||page==='rankings'||pageMetric)&&<section><h2 className="section-title">Regional analysis</h2><div className="grid xl:grid-cols-2 gap-4"><Chart title={m.label+' by province'} labels={data.provinces.map(x=>x.province)} values={data.provinces.map(x=>x[selected])} dark={dark} metric={selected} bar/><Ranking data={data} metric={selected}/></div>{page==='geography'&&<p className="muted text-sm mt-3">Province comparisons are available. Boundary map, district and station breakdowns require additional geographic data and API support.</p>}</section>}
{(page==='overview'||page==='events')&&<Chart title="Extreme event types" labels={data.event_types.map(x=>(({heat:'Extreme heat',cold:'Extreme cold',rain:'Heavy rainfall',wind:'Strong wind'} as Record<string,string>)[x.type]??x.type))} values={data.event_types.map(x=>x.count)} dark={dark} metric="events" bar/>}
{page==='events'&&<p className="muted text-sm">Severity distribution is not available in the current API.</p>}
{(page==='overview'||page==='quality')&&<Quality data={data}/>}
</>}
{(page==='overview'||page==='reports')&&<ExportPanel data={data} filters={filters}/>}</div>}
<footer className="muted text-xs mt-8 border-t pt-4">Afghanistan Weather Analytics · Academic DWDM project · SQL Server / FastAPI / React</footer></main></div>}
createRoot(document.getElementById('root')!).render(<App/>);
