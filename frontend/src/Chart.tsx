import {useEffect,useRef} from 'react';
import * as echarts from 'echarts';
import {metricColors} from './DashboardParts';
import type {Metric} from './DashboardParts';
export function Chart({labels,values,title,dark,bar=false,metric='temperature'}:{labels:string[],values:(number|null)[],title:string,dark:boolean,bar?:boolean,metric?:Metric}){
 const ref=useRef<HTMLDivElement>(null);
 useEffect(()=>{if(!ref.current)return;const chart=echarts.init(ref.current,dark?'dark':undefined);chart.setOption({backgroundColor:'transparent',tooltip:{trigger:'axis'},grid:{left:55,right:20,top:20,bottom:55},xAxis:{type:'category',data:labels,axisLabel:{rotate:labels.length>8?40:0}},yAxis:{type:'value'},series:[{type:bar?'bar':'line',data:values,smooth:!bar,connectNulls:false,itemStyle:{color:metricColors[metric]}}]});const ro=new ResizeObserver(()=>chart.resize());ro.observe(ref.current);return()=>{ro.disconnect();chart.dispose();};},[labels,values,dark,bar,metric]);
 return <section className="panel"><h2>{title}</h2><div ref={ref} className="chart" role="img" aria-label={title}/><details><summary>View data</summary><table><tbody>{labels.map((l,i)=><tr key={l}><th>{l}</th><td>{values[i]??'—'}</td></tr>)}</tbody></table></details></section>;
}
