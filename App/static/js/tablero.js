'use strict';
(() => {
 const d=JSON.parse(document.getElementById('datos-tablero').textContent);
 if(!window.Highcharts){document.getElementById('chart-status').textContent='Highcharts no se pudo cargar; consulta las tablas o descarga el reporte.';return;}
 for(const [key,type] of [['meses','column'],['estados','pie'],['notas','pie'],['diagnosticos','bar']]){
  const rows=d[key];
  Highcharts.chart('chart-'+key,{chart:{type},title:{text:null},credits:{enabled:true},legend:{enabled:type==='pie'},xAxis:{categories:rows.map(r=>r[0])},yAxis:{min:0,title:{text:'Cantidad'},allowDecimals:false},tooltip:{valueDecimals:0},series:[{name:'Cantidad',data:type==='pie'?rows.map(r=>({name:r[0],y:r[1]})):rows.map(r=>r[1])}]});
 }
})();
