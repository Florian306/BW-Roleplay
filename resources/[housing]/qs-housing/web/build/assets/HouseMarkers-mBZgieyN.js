import{r as d,u as y,a as u,b as h,j as t}from"./index-CVgH7SCZ.js";import{M as w,P as j,L as v}from"./HouseMap-DTJ2OR5L.js";const b=[-119.43,58.84],f=1.421,p=new Map,N=(n,a,l)=>{const r=`${n}-${a}-${l}`;if(p.has(r))return p.get(r);let s="#22d3ee";a&&l!=="rentable"&&l!=="player_selling"?s="#ef4444":l==="rentable"?s="#f59e0b":l==="player_selling"&&(s="#f97316"),n&&(s="#3b82f6");const o=v.divIcon({className:"custom-house-marker",html:`
            <div style="
                width: 32px;
                height: 32px;
                background: ${s};
                border: 3px solid white;
                border-radius: 50% 50% 50% 0;
                transform: rotate(-45deg);
                box-shadow: 0 4px 12px rgba(0,0,0,0.4);
                display: flex;
                align-items: center;
                justify-content: center;
                transition: all 0.2s ease;
            ">
                <svg style="transform: rotate(45deg); width: 16px; height: 16px; color: white;" viewBox="0 0 24 24" fill="currentColor">
                    <path d="M10 20v-6h4v6h5v-8h3L12 3 2 12h3v8z"/>
                </svg>
            </div>
        `,iconSize:[32,32],iconAnchor:[16,32],popupAnchor:[0,-32]});return p.set(r,o),o};function k({houses:n,selectedHouse:a,onSelectHouse:l}){const{t:r}=y(),s=u(h),m=d.useCallback(e=>new Intl.NumberFormat(s?.intl?.locales||"en-US",{style:"currency",currency:"USD",maximumFractionDigits:0,...s?.intl?.options}).format(e),[s]),o=d.useCallback((e,c)=>[b[0]+f/100*c,b[1]+f/100*e],[]),g=d.useMemo(()=>n.map(e=>{const c=o(e.coords.x,e.coords.y),i=a?.id===e.id,x=N(i,e.owned,e.sellType);return{house:e,position:c,icon:x,isSelected:i}}),[n,a,o]);return t.jsx(t.Fragment,{children:g.map(({house:e,position:c,icon:i,isSelected:x})=>t.jsx(w,{position:c,icon:i,eventHandlers:{click:()=>l(e)},children:t.jsx(j,{className:"house-popup",closeButton:!1,children:t.jsx("div",{className:"min-w-[60px] p-0",children:t.jsxs("div",{className:"bg-slate-800 rounded-lg overflow-hidden",children:[e.photos?.[0]&&t.jsx("img",{src:e.photos[0],alt:e.name,className:"w-full h-24 object-cover"}),t.jsxs("div",{className:"p-3",children:[t.jsx("h4",{className:"font-semibold text-white text-sm",children:e.name}),t.jsx("p",{className:"text-xs text-slate-400 truncate",children:e.address}),t.jsxs("div",{className:"flex items-center justify-between mt-2",children:[t.jsx("span",{className:`text-xs px-2 py-0.5 rounded ${e.owned&&e.sellType!=="rentable"&&e.sellType!=="player_selling"?"bg-red-500/20 text-red-400":e.sellType==="rentable"?"bg-amber-500/20 text-amber-400":e.sellType==="player_selling"?"bg-orange-500/20 text-orange-400":"bg-cyan-500/20 text-cyan-400"}`,children:e.owned&&e.sellType!=="rentable"&&e.sellType!=="player_selling"?r("housebrowser.sold"):e.sellType==="rentable"?r("housebrowser.for_rent"):e.sellType==="player_selling"?r("housebrowser.sold_by_player"):r("housebrowser.for_sale")}),t.jsx("span",{className:"font-bold text-cyan-400 text-sm",children:m(e.price)})]})]})]})})})},e.id))})}const T=d.memo(k);export{T as default};
