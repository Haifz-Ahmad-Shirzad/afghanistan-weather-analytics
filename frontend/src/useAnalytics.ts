import {useEffect,useState} from 'react';
import type {Dashboard,Meta,Filters} from './DashboardParts';
const API=(import.meta.env.VITE_API_URL||(import.meta.env.DEV?'http://localhost:8000':'')).replace(/\/$/,'');
async function get<T>(path:string,signal:AbortSignal):Promise<T>{if(!API)throw Error('Set VITE_API_URL to the backend URL.');const r=await fetch(API+path,{signal});if(!r.ok)throw Error('API request failed: '+r.status);return r.json();}
export function useAnalytics(filters:Filters,retry:number){
const [meta,setMeta]=useState<Meta>(),[data,setData]=useState<Dashboard>(),[error,setError]=useState(''),[metaError,setMetaError]=useState(''),[loading,setLoading]=useState(true);
useEffect(()=>{const c=new AbortController();setMetaError('');get<Meta>('/api/v1/metadata',c.signal).then(v=>{if(!c.signal.aborted)setMeta(v)}).catch(e=>{if(!c.signal.aborted)setMetaError(String(e))});return()=>c.abort()},[retry]);
useEffect(()=>{const c=new AbortController();setLoading(true);setData(undefined);setError('');const q=new URLSearchParams();Object.entries(filters).forEach(([k,v])=>{if(v)q.set(k==='season'?'season_name':k,v)});get<Dashboard>('/api/v1/dashboard?'+q,c.signal).then(v=>{if(!c.signal.aborted)setData(v)}).catch(e=>{if(!c.signal.aborted)setError(String(e))}).finally(()=>{if(!c.signal.aborted)setLoading(false)});return()=>c.abort()},[filters,retry]);
return {meta,data,error,metaError,loading};
}
