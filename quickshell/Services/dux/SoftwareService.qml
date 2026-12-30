pragma ComponentBehavior: Bound
import QtQuick

// Shared by the app and home widget. Operations belong to the Go supervisor.
Item {
    id: service
    visible: false
    required property var backend
    property bool mutationsAllowed: true
    property var snapshot: ({flatpak:false,atomic:{},operations:[]})
    property var items: []
    property string mode: "installed"
    property string query: ""
    property string error: ""
    property bool loading: false
    property bool checkingAtomic: false
    property var atomicCheck: null
    property int generation: 0
    property var activityNotice: null
    property int noticeSerial: 0
    property bool showActivityRequested: false
    property var requestedEntry: null
    property var knownOperations: null
    property var iconsById: ({})
    readonly property bool connected: backend.connected
    readonly property var operations: snapshot.operations || []
    readonly property bool busy: operations.some(function(op) {
        return op.state === "running" || op.state === "cancelling" || op.state === "queued"
    })
    readonly property int updateCount: snapshot.updateCount === undefined ? -1 : snapshot.updateCount

    function trackOperations(next) {
        const previous=knownOperations
        const known={}
        for (const op of next) {
            known[op.id]=op.state
            if (previous && (!Object.prototype.hasOwnProperty.call(previous,op.id) || previous[op.id] !== op.state)) {
                activityNotice=op
                ++noticeSerial
            }
        }
        knownOperations=known
    }
    function requestActivity() { showActivityRequested=true }
    function requestEntry(entry) { requestedEntry=entry }

    function refreshStatus() {
        if (!connected) return
        backend.call("software.status",null,function(result) {
            if (!result.error) {
                const next=Object.assign({},result)
                service.trackOperations(next.operations || [])
                if (service.snapshot.updateCount !== undefined) next.updateCount=service.snapshot.updateCount
                service.snapshot=next
            }
        })
    }
    function refreshCatalog(nextMode, text) {
        mode=nextMode; query=text || ""; error=""; items=[]
        const ticket=++generation
        if (!connected) { loading=false; error="Supervisor desconectado."; return }
        if (mode === "atomic") { loading=false; refreshStatus(); return }
        loading=true
        backend.call("software.catalog",{mode:mode,query:query},function(result) {
            if (ticket !== service.generation) return
            service.loading=false
            if (result.error) service.error=String(result.error)
            else {
                service.items=result.items || []
                service.error=result.warning || ""
                if (service.mode === "updates" || service.mode === "updates-cached")
                    service.snapshot=Object.assign({},service.snapshot,{updateCount:service.items.length})
            }
        })
    }
    function refreshCachedUpdates() {
        if (!connected) return
        backend.call("software.catalog",{mode:"updates-cached"},function(result) {
            if (!result.error) service.snapshot=Object.assign({},service.snapshot,{
                updateCount:(result.items || []).length
            })
        })
    }
    function checkAtomic() {
        if (!connected || checkingAtomic) return
        checkingAtomic=true
        atomicCheck=null
        backend.call("software.atomic-check",null,function(result) {
            service.checkingAtomic=false
            if (result.error) service.error=String(result.error)
            else service.atomicCheck=result
        })
    }
    function start(kind, entry) {
        if (!connected || !mutationsAllowed) return
        const p=entry || ({})
        if (p.id && p.icon) {
            const icons=Object.assign({},iconsById)
            icons[p.id]=p.icon
            iconsById=icons
        }
        backend.call("software.start",{confirmed:true,kind:kind,appId:p.id || "",
            remote:kind === "install" ? p.remote || "" : "",
            scope:kind === "atomic-upgrade" || kind === "add-flathub" ? "" : p.installation || "system"},function(result) {
            if (result.error) {
                service.error=String(result.error)
                service.activityNotice={kind:kind,appId:p.id || "",state:"failed",message:String(result.error)}
                ++service.noticeSerial
            } else if (result.id) {
                const next=service.operations.filter(function(op) { return op.id !== result.id }).concat([result])
                service.trackOperations(next)
                service.snapshot=Object.assign({},service.snapshot,{operations:next})
            }
            service.refreshStatus()
        })
    }
    function cancelOperation(id) {
        if (!connected || !mutationsAllowed) return
        backend.call("software.cancel",{confirmed:true,id:id},function(result) {
            if (result.error) service.error=String(result.error)
            service.refreshStatus()
        })
    }
    onConnectedChanged: {
        if (connected) { refreshStatus(); refreshCachedUpdates() }
        else {
            snapshot=({flatpak:false,atomic:{},operations:[]})
            loading=false; checkingAtomic=false; atomicCheck=null; ++generation
            knownOperations=null; activityNotice=null; showActivityRequested=false
        }
    }
    Timer {
        interval: 1800000; repeat: true; running: service.connected
        onTriggered: service.refreshCachedUpdates()
    }
    Timer {
        interval: 3000; repeat: true; running: service.connected && service.busy
        onTriggered: {
            service.backend.call("software.operations",null,function(result) {
                if (result.error) return
                const wasBusy=service.busy
                service.trackOperations(result.operations || [])
                service.snapshot=Object.assign({},service.snapshot,{operations:result.operations || []})
                if (wasBusy && !service.busy) {
                    service.atomicCheck=null
                    service.refreshStatus()
                    service.refreshCachedUpdates()
                    service.refreshCatalog(service.mode,service.query)
                }
            })
        }
    }
}
