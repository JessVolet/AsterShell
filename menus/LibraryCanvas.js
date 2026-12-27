.pragma library

function rect(c,x,y,w,h,r) {
    r = Math.max(0, Math.min(r,w/2,h/2))
    c.beginPath(); c.moveTo(x+r,y); c.lineTo(x+w-r,y)
    c.quadraticCurveTo(x+w,y,x+w,y+r); c.lineTo(x+w,y+h-r)
    c.quadraticCurveTo(x+w,y+h,x+w-r,y+h); c.lineTo(x+r,y+h)
    c.quadraticCurveTo(x,y+h,x,y+h-r); c.lineTo(x,y+r)
    c.quadraticCurveTo(x,y,x+r,y); c.closePath()
}
function box(c,x,y,w,h,r,color) { rect(c,x,y,w,h,r); c.fillStyle=color; c.fill() }
function text(c,s,x,y,size,color,weight,max) {
    c.font=(weight || "normal") + " " + size + "px sans-serif"
    c.fillStyle=color; c.textBaseline="middle"
    let t=String(s || "")
    if (max > 0 && c.measureText(t).width > max) {
        while (t.length && c.measureText(t+"…").width > max) t=t.slice(0,-1)
        t+="…"
    }
    c.fillText(t,x,y)
}
function lines(c,s,x,y,w,size,color,count) {
    c.font=size+"px sans-serif"
    const words=String(s || "").split(/\s+/); let line="", n=0
    for (let i=0;i<words.length && n<count;i++) {
        let next=line ? line+" "+words[i] : words[i]
        if (line && c.measureText(next).width>w) {
            text(c,line,x,y+n*size*1.4,size,color,"normal",w); n++; line=words[i]
        } else line=next
    }
    if (line && n<count) text(c,line,x,y+n*size*1.4,size,color,"normal",w)
}
// Centered crop or containment using one scale factor for both axes.
function imageRect(sw,sh,w,h,contain) {
    if (!(sw>0 && sh>0 && w>0 && h>0)) return null
    const scale=contain ? Math.min(w/sw,h/sh) : Math.max(w/sw,h/sh)
    const dw=sw*scale, dh=sh*scale
    return {x:(w-dw)/2,y:(h-dh)/2,w:dw,h:dh}
}
function art(c,path,x,y,w,h,r,load,contain) {
    if (!path) return false
    const size=load(path)
    if (!size || !size.w || !size.h) return false
    const dst=imageRect(size.w,size.h,w,h,contain)
    if (!dst) return false
    c.save(); rect(c,x,y,w,h,r); c.clip()
    // Clip the uniformly scaled image to the destination bounds.
    c.drawImage(path,x+dst.x,y+dst.y,dst.w,dst.h)
    c.restore(); return true
}
function fallbackArt(c,x,y,w,h,r,p) {
    c.save(); rect(c,x,y,w,h,r); c.clip()
    const g=c.createLinearGradient(x,y,x+w,y+h)
    g.addColorStop(0,p.accent); g.addColorStop(1,p.surface)
    c.fillStyle=g; c.fillRect(x,y,w,h)
    // The same folded geometry used by the home library tile.
    const foldScale=Math.min(w*0.64/330,h/310)
    const fw=330*foldScale, fx=x+w-fw, fy=y+(h-310*foldScale)/2
    const faces=[
        [[12,279],[102,204],[320,190],[330,270],[186,294]],
        [[12,279],[68,222],[232,175],[330,203],[184,281]],
        [[68,222],[98,151],[330,110],[232,175]],
        [[98,151],[70,62],[330,14],[245,105]],
        [[98,151],[175,65],[285,0],[330,0],[330,110]]
    ]
    faces.forEach((face,i) => {
        c.beginPath()
        face.forEach((point,j) => {
            const px=fx+point[0]*foldScale, py=fy+point[1]*foldScale
            if (j) c.lineTo(px,py); else c.moveTo(px,py)
        })
        c.closePath()
        const shade=c.createLinearGradient(fx,y,fx+fw,y+h)
        shade.addColorStop(0,i%2 ? "rgba(0,0,0,0.42)" : "rgba(255,255,255,0.42)")
        shade.addColorStop(1,i%2 ? "rgba(0,0,0,0.20)" : "rgba(0,0,0,0.15)")
        c.fillStyle=shade; c.fill()
    })
    c.restore()
}
function fallbackIcon(c,x,y,size,p) {
    box(c,x,y,size,size,size*0.22,p.accent)
    c.save(); c.translate(x,y); c.scale(size/40,size/40)
    c.strokeStyle=p.onAccent; c.lineWidth=2; c.lineCap="round"; c.lineJoin="round"
    c.beginPath(); c.moveTo(12,13); c.quadraticCurveTo(9,13,7,21)
    c.lineTo(6,26); c.quadraticCurveTo(7,30,11,27); c.lineTo(15,24)
    c.lineTo(25,24); c.lineTo(29,27); c.quadraticCurveTo(33,30,34,26)
    c.lineTo(32,18); c.quadraticCurveTo(30,12,26,13); c.closePath(); c.stroke()
    c.beginPath(); c.moveTo(13,16); c.lineTo(13,22); c.moveTo(10,19); c.lineTo(16,19)
    c.moveTo(25,18); c.lineTo(26,18); c.moveTo(28,21); c.lineTo(29,21); c.stroke()
    c.restore()
}
function drawContent(c,w,h,s,p,load) {
    const hits=[]
    function hit(x,y,w,h,action,value) { hits.push({x:x,y:y,w:w,h:h,action:action,value:value}) }
    // The shell supplies the wallpaper and the glass frame.
    if (s.selected) {
        if (s.bg) {
            c.save(); c.globalAlpha=0.20
            art(c,s.bg,0,0,w,h,20,load,s.bgFit === "contain")
            c.restore()
        }
        const g=s.selected, pad=18, heroH=Math.min(h*0.34,260)
        c.save(); rect(c,0,0,w,heroH,24); c.clip()
        if (!art(c,s.hero,0,0,w,heroH,24,load,s.bannerFit === "contain")) fallbackArt(c,0,0,w,heroH,24,Object.assign({},p,{accent:s.color}))
        const fade=c.createLinearGradient(0,heroH*0.2,0,heroH)
        fade.addColorStop(0,"rgba(0,0,0,0.12)"); fade.addColorStop(1,"rgba(0,0,0,0.75)")
        c.fillStyle=fade; c.fillRect(0,0,w,heroH); c.restore()
        box(c,pad,8,125,40,20,p.surface)
        box(c,w-pad-135,8,140,40,20,p.surface)
        text(c,"←  Biblioteca",pad+10,28,17,p.text,"bold",110); hit(pad,8,125,40,"back")
        text(c,g.is_favorite || g.favorite ? "♥  Favorito" : "♡  Favorito",w-pad-125,28,17,p.text,"bold",125)
        hit(w-pad-135,8,140,44,"favorite")
        const size=Math.max(24,Math.min(s.iconSize || 64,104,heroH-60,w*0.30))
        const iy=heroH-12-size, tx=pad+size+14
        if (!art(c,s.icon,pad,iy,size,size,12,load,s.iconFit !== "cover")) fallbackIcon(c,pad,iy,size,p)
        text(c,g.title,tx,heroH-62,Math.min(32,w*0.045),"#ffffff","bold",w-tx-pad)
        text(c,(g.platform || "Sin plataforma")+"   ·   "+s.achievementLabel+"   ·   "+s.time,tx,heroH-31,15,"#ffffff","normal",w-tx-pad)
        const by=heroH+12
        box(c,pad,by,120,42,21,p.accent); text(c,"▶  Jugar",pad+23,by+21,17,p.onAccent,"bold",100)
        hit(pad,by,120,42,"play")
        box(c,pad+130,by,Math.min(145,w-pad*2-130),42,21,p.container)
        text(c,"Editar arte",pad+144,by+21,16,p.text,"bold",Math.min(115,w-pad*2-154))
        hit(pad+130,by,Math.min(145,w-pad*2-130),42,"editAssets")
        const ty=by+56, tabs=["Resumen","Logros","Detalles"], tw=Math.min(145,(w-2*pad)/3)
        tabs.forEach((t,i) => {
            if (s.tab===i) box(c,pad+i*tw,ty,tw-4,40,20,p.container)
            text(c,t,pad+i*tw+12,ty+20,16,s.tab===i?p.accent:p.muted,"bold",tw-22)
            hit(pad+i*tw,ty,tw,40,"tab",i)
        })
        const cy=ty+60, bottom=h-48
        if (bottom>cy) box(c,0,cy-8,w,bottom-cy+8,20,alpha(p.container,0.70))
        c.save(); c.beginPath(); c.rect(pad,cy,w-2*pad,Math.max(0,bottom-cy)); c.clip()
        if (s.tab===0) lines(c,s.summary || "No hay una sinopsis disponible en el catálogo.",pad,cy+12,w-2*pad,17,p.text,Math.max(1,Math.floor((bottom-cy)/24)))
        if (s.tab===1) {
            if (!s.achievements.length) text(c,s.achievementMessage,pad,cy+12,16,p.muted,"normal",w-2*pad)
            s.achievements.forEach((a,i) => {
                const y=cy+i*54-s.scroll
                if (y+48<cy || y>bottom) return
                box(c,pad,y,w-2*pad,48,12,p.container)
                text(c,a.DateEarned ? "✓" : "○",pad+14,y+24,18,p.accent,"bold")
                text(c,a.Title,pad+42,y+15,16,p.text,"bold",w-2*pad-60)
                text(c,a.Description,pad+42,y+35,13,p.muted,"normal",w-2*pad-60)
            })
        }
        if (s.tab===2) {
            const rows=[["Plataforma",g.platform || "Sin plataforma"],["Versión",g.version || "Sin datos"],
                ["Última sesión",s.date],["Favorito",g.is_favorite || g.favorite ? "Sí" : "No"]]
            rows.forEach((r,i) => text(c,r[0]+"  ·  "+r[1],pad,cy+14+i*28,16,p.text,"normal",w-2*pad))
        }
        c.restore()
    } else {
        drawBrowser(c,w,h,s,p,load,hit)
    }
    const footer=s.selected ? "← → Pestañas    ↑ ↓ Desplazar    F / X Favorito    Enter Jugar    Esc Volver" :
        "← → Plataformas    ↑ ↓ Juegos    Enter / A Abrir    P Jugar    E Arte    Esc Volver"
    text(c,footer,18,h-15,12,p.muted,"normal",w-36)
    if (s.toast) {
        c.font="bold 15px sans-serif"
        const tw=Math.min(w-24,c.measureText(s.toast).width+32), tx=(w-tw)/2
        box(c,tx,h-66,tw,38,19,p.accent)
        text(c,s.toast,tx+16,h-47,15,p.onAccent,"bold",tw-32)
    }
    if (s.hover) {
        const t=s.hover
        rect(c,t.x+1,t.y+1,t.w-2,t.h-2,12)
        c.strokeStyle=p.accent; c.lineWidth=1; c.stroke()
    }
    return hits
}

function alpha(hex, a) {
    const v=String(hex).replace("#","")
    if (v.length !== 6) return hex
    return "rgba("+parseInt(v.slice(0,2),16)+","+parseInt(v.slice(2,4),16)+","+parseInt(v.slice(4,6),16)+","+a+")"
}
function outline(c,x,y,w,h,r,color) {
    rect(c,x+1,y+1,w-2,h-2,r); c.strokeStyle=color; c.lineWidth=2; c.stroke()
}
function folderIcon(c,x,y,size,index,p,active) {
    const bg=active ? p.primaryContainer : p.container
    box(c,x,y,size,size,12,bg)
    c.save(); c.translate(x,y); c.scale(size/40,size/40)
    c.strokeStyle=active ? p.onPrimaryContainer : p.muted
    c.lineWidth=2; c.lineJoin="round"; c.lineCap="round"
    if (index===0) {
        c.beginPath(); c.arc(20,20,10,0,Math.PI*2); c.stroke()
        c.beginPath(); c.moveTo(20,14); c.lineTo(20,20); c.lineTo(25,23); c.stroke()
    } else if (index===1) {
        c.beginPath(); c.moveTo(20,29); c.bezierCurveTo(5,20,11,10,20,16)
        c.bezierCurveTo(29,10,35,20,20,29); c.stroke()
    } else {
        c.beginPath(); c.moveTo(10,14); c.lineTo(17,14); c.lineTo(20,17); c.lineTo(30,17)
        c.lineTo(30,28); c.lineTo(10,28); c.closePath(); c.stroke()
    }
    c.restore()
}
// Shared geometry for the platform carousel, vertical list and preview.
function layout(w,h) {
    const gap=Math.min(18,Math.max(8,w*0.018)), narrow=w<660
    const tile=Math.min(132,Math.max(104,w/7))
    const railTop=narrow ? 145 : 105, railHeight=tile+4
    const top=railTop+railHeight+16, bottom=Math.max(top+1,h-48)
    const listWidth=narrow ? w : Math.min(420,Math.max(235,(w-gap)*0.36))
    const rowHeight=92
    return {gap:gap,railTop:railTop,railHeight:railHeight,top:top,bottom:bottom,
        tile:tile,columns:1,size:72,labelHeight:0,stride:rowHeight,rowHeight:rowHeight,
        listWidth:listWidth,previewX:listWidth+gap,narrow:narrow}
}
function gridScroll(l,count,offset) {
    const height=l.bottom-l.top, total=Math.max(0,count*l.rowHeight-6)
    const row=clampGrid(offset,0,Math.max(0,count-1))
    return clampGrid(row*l.rowHeight+l.rowHeight/2-height/2,0,Math.max(0,total-height))
}
function clampGrid(n,a,b) { return Math.max(a,Math.min(b,n)) }
function bounds(w,h) {
    const x=Math.min(48,Math.max(16,w*0.04)), y=Math.min(104,Math.max(76,h*0.11))
    return {x:x,y:y,w:Math.max(1,w-2*x),h:Math.max(1,h-y-24)}
}
function platformMark(c,f,x,y,size,p,active,index) {
    const ink=active ? p.onPrimaryContainer : p.muted
    if (index<2) {
        folderIcon(c,x,y,size,index,p,active)
        return
    }
    c.save(); c.translate(x,y); c.scale(size/40,size/40)
    c.strokeStyle=ink; c.fillStyle=ink; c.lineWidth=2
    c.lineJoin="round"; c.lineCap="round"
    const label=String(f.label || "").toUpperCase()
    if (/^(NDS|3DS|DS|PSP|GBA|GB|GBC|VITA)$/.test(label)) {
        rect(c,5,8,30,24,5); c.stroke()
        rect(c,12,12,16,15,2); c.stroke()
        c.beginPath(); c.moveTo(7,20); c.lineTo(11,20); c.moveTo(9,18); c.lineTo(9,22); c.stroke()
        c.beginPath(); c.arc(31,20,1.5,0,Math.PI*2); c.fill()
    } else if (/^(NES|SNES|N64|GC|WII|PS[1-5]?|GEN|MD|DC|SATURN|XBOX)$/.test(label)) {
        rect(c,4,12,32,17,7); c.stroke()
        c.beginPath()
        c.moveTo(9,20); c.lineTo(17,20)
        c.moveTo(13,16); c.lineTo(13,24)
        c.stroke()
        c.beginPath(); c.arc(26,18,1.6,0,Math.PI*2); c.fill()
        c.beginPath(); c.arc(30,22,1.6,0,Math.PI*2); c.fill()
    } else {
        rect(c,5,8,30,21,4); c.stroke()
        c.beginPath(); c.moveTo(15,33); c.lineTo(25,33); c.moveTo(20,29); c.lineTo(20,33); c.stroke()
        c.font="bold 9px sans-serif"; c.textAlign="center"; c.textBaseline="middle"
        c.fillText(label.slice(0,4),20,19)
    }
    c.restore()
}
function drawBrowser(c,w,h,s,p,load,hit) {
    const l=layout(w,h)
    function button(label,action,x,y,bw,primary,index) {
        if (bw<22) return
        box(c,x,y,bw,34,17,primary ? p.primaryContainer : p.container)
        text(c,label,x+Math.min(10,bw*0.10),y+17,14,primary ? p.onPrimaryContainer : p.text,"bold",bw-Math.min(20,bw*0.20))
        if (s.focusZone===2 && s.actionIndex===index) outline(c,x,y,bw,34,17,p.accent)
        hit(x,y,bw,34,action)
    }
    const mw=Math.min(105,(w-24)/3), mx=l.narrow ? 0 : w-3*mw-12, my=l.narrow ? 95 : 55
    button("Añadir","add",mx,my,mw,false,4)
    button("Scrapear","scrape",mx+mw+6,my,mw,false,5)
    button("Ajustes","settings",mx+2*(mw+6),my,mw,false,6)
    const tile=l.tile, railY=l.railTop
    const maxScroll=Math.max(0,s.folders.length*tile-w)
    const railScroll=clampGrid((s.folderOffset+0.5)*tile-w/2,0,maxScroll)
    c.save(); c.beginPath(); c.rect(0,railY,w,l.railHeight); c.clip()
    s.folders.forEach((f,i) => {
        const x=i*tile-railScroll, chosen=i===s.folderIndex
        if (x+tile<0 || x>w) return
        const card=tile-6, imageSize=card-34, ix=x+(tile-imageSize)/2
        box(c,x+2,railY+2,card,card,18,chosen ? p.primaryContainer : p.surface)
        const platformArt=s.platformArtFor ? s.platformArtFor(f) : ""
        if (!art(c,platformArt,ix,railY+6,imageSize,imageSize,0,load,true))
            platformMark(c,f,ix+(imageSize-48)/2,railY+6+(imageSize-48)/2,48,p,chosen,i)
        c.font="bold 14px sans-serif"; c.textAlign="center"; c.textBaseline="middle"
        c.fillStyle=chosen ? p.onPrimaryContainer : p.text
        let label=f.label
        while (label.length && c.measureText(label).width>tile-18) label=label.slice(0,-1)
        c.fillText(label,x+tile/2,railY+card-13)
        c.textAlign="left"
        if (chosen && s.railFocused) outline(c,x+2,railY+2,card,card,18,p.accent)
        const hx=Math.max(0,x+2), right=Math.min(w,x+tile-4)
        if (right>hx) hit(hx,railY,right-hx,l.railHeight,"folder",i)
    })
    c.restore()
    const rows=s.rowsFor ? s.rowsFor(s.games,s.offset,l.listWidth,l.bottom-l.top) : {
        items:s.games.map((g,i) => ({y:i*l.rowHeight,h:l.rowHeight,size:52})),
        scroll:gridScroll(l,s.games.length,s.offset)
    }
    c.save(); c.beginPath(); c.rect(0,l.top,l.listWidth,l.bottom-l.top); c.clip()
    s.games.forEach((g,i) => {
        const row=rows.items[i], y=l.top+row.y-rows.scroll, height=row.h-6
        const chosen=i===s.gameIndex && (s.focusZone===0 || s.focusZone===undefined)
        if (y+height<l.top || y>l.bottom) return
        box(c,0,y,l.listWidth,height,14,chosen ? p.primaryContainer : p.surface)
        if (chosen) outline(c,0,y,l.listWidth,height,14,p.accent)
        const path=s.coverFor ? s.coverFor(g) : s.iconFor(g)
        const iy=y+(height-row.size)/2, tx=row.size+18
        if (!art(c,path,7,iy,row.size,row.size,10,load,!s.iconFitFor || s.iconFitFor(g)!=="cover"))
            fallbackIcon(c,7,iy,row.size,p)
        text(c,g.title,tx,y+height/2-9,16,chosen ? p.onPrimaryContainer : p.text,"bold",l.listWidth-tx-8)
        text(c,ModelTime(g.playtime_sec),tx,y+height/2+11,13,chosen ? p.onPrimaryContainer : p.muted,"normal",l.listWidth-tx-8)
        const hy=Math.max(l.top,y), hb=Math.min(l.bottom,y+height)
        if (hb>hy) hit(0,hy,l.listWidth,hb-hy,"game",i)
    })
    c.restore()
    if (!s.games.length) {
        box(c,0,l.top,l.listWidth,56,14,p.surface)
        text(c,s.empty,10,l.top+27,14,p.muted,"normal",l.listWidth-20)
        if (s.canSync) { box(c,0,l.top+64,124,38,19,p.primaryContainer); text(c,"Sincronizar",12,l.top+83,14,p.onPrimaryContainer,"bold",105); hit(0,l.top+64,124,38,"sync") }
    }
    const previewAvailable=l.bottom-l.top
    if (s.game && !l.narrow && previewAvailable>=172) {
        const x=l.previewX, pw=w-x, y=l.top, available=l.bottom-y
        if (pw>40 && available>80) {
            const pad=Math.min(16,pw*0.04), inner=pw-2*pad
            const size=Math.min(s.iconSize || 48,inner*0.24,available*0.30)
            const bannerH=Math.max(28,Math.min(176,available-size-2*pad-62,available*0.42,inner*0.34))
            const infoY=y+pad+bannerH+12
            const infoHeight=Math.max(size,45)
            let by=infoY+infoHeight+10
            const showDate=by+28+34+pad<=y+available
            const showSummary=showDate && s.summary && by+28+46+34+pad<=y+available
            const cardHeight=by-y+(showDate ? 28 : 0)+(showSummary ? 46 : 0)+34+pad
            box(c,x,y,pw,cardHeight,20,p.surface)
            if (!art(c,s.hero,x+pad,y+pad,inner,bannerH,12,load,s.bannerFit==="contain"))
                fallbackArt(c,x+pad,y+pad,inner,bannerH,12,Object.assign({},p,{accent:s.color}))
            if (!art(c,s.icon,x+pad,infoY,size,size,10,load,s.iconFit!=="cover"))
                fallbackIcon(c,x+pad,infoY,size,p)
            const tx=x+pad+size+12
            text(c,s.game.title,tx,infoY+infoHeight/2-9,20,p.text,"bold",x+pw-pad-tx)
            text(c,(s.game.platform || "Sin plataforma")+"  ·  "+s.time,tx,infoY+infoHeight/2+14,14,p.muted,"normal",x+pw-pad-tx)
            if (showDate) {
                text(c,"Última sesión  ·  "+s.date,x+pad,by+10,14,p.muted,"normal",inner)
                by+=28
                if (showSummary) {
                    lines(c,s.summary,x+pad,by+10,inner,15,p.text,2)
                    by+=48
                }
            }
            gameActions(x+pad,by,inner)
        }
    } else if (s.game) {
        gameActions(0,55,l.narrow ? w : mx-12)
    }
    function gameActions(x,y,width) {
        const bw=Math.min(105,(width-18)/4)
        button("Ficha","detail",x,y,bw,true,0)
        button("Jugar","play",x+bw+6,y,bw,false,1)
        button("+ Inicio","pin",x+2*(bw+6),y,bw,false,2)
        button("Editar arte","editAssets",x+3*(bw+6),y,bw,false,3)
    }
}
function ModelTime(sec) {
    const m=Math.floor(Math.max(0,Number(sec)||0)/60)
    return Math.floor(m/60)+" h "+m%60+" min"
}
function draw(c,w,h,s,p,load) {
    // Preserve the shell frame and top status island around the library.
    const b=bounds(w,h), mx=b.x, my=b.y, iw=b.w, ih=b.h
    c.save(); c.translate(mx,my)
    c.beginPath(); c.rect(0,0,iw,ih); c.clip()
    const local=Object.assign({},s,{hover:s.hover ? Object.assign({},s.hover,{x:s.hover.x-mx,y:s.hover.y-my}) : null})
    const hits=drawContent(c,iw,ih,local,p,load)
    c.restore()
    return hits.map(t => Object.assign({},t,{x:t.x+mx,y:t.y+my}))
}
