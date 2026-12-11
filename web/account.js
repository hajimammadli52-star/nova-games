(() => {
    'use strict';

    let readLocal;
    let openProfile;
    let answered;
    let replyValue;
    let appAuth;
    let authApi;
    let backend;
    let chooseSave;
    let SaveConflict;
    let currentUid = '';
    let revision = 0;
    let generation = 0;
    let pending = '';
    let saving = false;
    let connected = false;
    let starting = false;
    let button;
    let exit;
    let status;

    const callGame = (fn, ...args) => {
        answered = false;
        fn(...args);
        if (!answered) throw new Error('Game save bridge did not reply');
        return replyValue;
    };
    const hashOf = raw => raw ? JSON.parse(raw).sha : '';
    const markerKey = uid => 'duman.cloud.revision.' + uid;
    const setStatus = (text, nextAction) => {
        status.textContent = text;
        if (nextAction) button.textContent = nextAction;
    };
    const setMarker = (uid, hash) => localStorage.setItem(markerKey(uid), JSON.stringify({ revision, hash }));

    async function flush() {
        if (saving || !pending || !connected || !navigator.onLine) return;
        const uid = currentUid;
        const epoch = generation;
        saving = true;
        try {
            while (epoch === generation && pending && connected) {
                const raw = pending;
                const hash = hashOf(raw);
                setStatus('Saxlanır…');
                const savedRevision = await backend.write(uid, revision, hash, raw);
                if (epoch !== generation) return;
                revision = savedRevision;
                setMarker(uid, hash);
                if (pending === raw) pending = '';
                setStatus('Buludda saxlanıb');
            }
        } catch (error) {
            if (epoch !== generation) return;
            if (error instanceof SaveConflict) {
                connected = false;
                setStatus('Başqa cihazda yeni qeyd var. Bu cihazdakı oyun qorunub.', 'Qeydləri yoxla');
            } else {
                setStatus('Qeyd bu cihazda saxlanıb. Buluda yazmaq üçün yenilə.', 'Yenilə');
            }
        } finally {
            saving = false;
            if (epoch !== generation) void flush();
        }
    }

    async function openAccount(user) {
        const epoch = ++generation;
        connected = false;
        pending = '';
        exit.hidden = !user;
        button.disabled = false;
        if (!user) {
            if (currentUid) callGame(openProfile, '', '');
            currentUid = '';
            setStatus('', 'Google ilə daxil ol');
            return;
        }
        button.disabled = true;
        setStatus('Qeyd yoxlanır…', 'Bulud yaddaşı');
        try {
            const remote = await backend.read(user.uid);
            if (epoch !== generation) return;
            const local = callGame(readLocal, user.uid);
            const marker = JSON.parse(localStorage.getItem(markerKey(user.uid)) || 'null');
            let selected = chooseSave({ local, localHash: hashOf(local), remote, marker });
            if (selected === 'conflict') {
                selected = window.confirm('Hesabda və bu cihazda fərqli oyunlar var. Buluddakı qeydi açmaq üçün OK bas. Ləğv etsən, hər iki qeyd qorunacaq.') ? 'remote' : 'cancel';
            }
            if (selected === 'cancel') {
                setStatus('Hər iki qeyd qorunur.', 'Qeydləri yoxla');
                return;
            }
            const guest = selected === 'empty' ? callGame(readLocal, '') : '';
            const migrated = guest && window.confirm('Bu brauzerdəki oyunu Google hesabına köçürək?');
            const snapshot = selected === 'remote' ? remote.raw : (migrated ? guest : local);
            const apply = selected === 'remote' || migrated;
            if (!callGame(openProfile, user.uid, apply ? snapshot : '')) throw new Error('Game refused cloud save');
            pending = '';
            currentUid = user.uid;
            revision = remote?.revision ?? 0;
            setMarker(user.uid, remote?.hash ?? '');
            connected = true;
            setStatus(remote ? 'Buludda saxlanıb' : 'Hesab qoşuldu', 'Bulud yaddaşı');
            if ((selected === 'local' || migrated) && snapshot) {
                pending = snapshot;
                await flush();
            }
        } catch {
            if (epoch === generation) setStatus('Bulud yaddaşı açılmadı. Bu cihazdakı qeyd qorunur.', 'Yenilə');
        } finally {
            if (epoch === generation) button.disabled = false;
        }
    }

    async function initialize() {
        const configResponse = await fetch('firebase-config.json', { cache: 'no-store' });
        if (!configResponse.ok || !configResponse.headers.get('content-type')?.includes('json')) return;
        const config = await configResponse.json();
        if (!config.apiKey || !config.authDomain || !config.projectId || !config.appId) return;

        const panel = document.createElement('div');
        panel.id = 'duman-account';
        button = document.createElement('button');
        exit = document.createElement('button');
        status = document.createElement('span');
        status.setAttribute('role', 'status');
        button.type = exit.type = 'button';
        exit.textContent = 'Çıxış';
        exit.hidden = true;
        panel.append(status, button, exit);
        document.body.append(panel);
        button.disabled = true;
        setStatus('', 'Google girişi hazırlanır…');
        try {
            const sdk = 'https://www.gstatic.com/firebasejs/11.10.0/';
            const [apps, auth, firestore, storage] = await Promise.all([
                import(sdk + 'firebase-app.js'),
                import(sdk + 'firebase-auth.js'),
                import(sdk + 'firebase-firestore.js'),
                import('./cloud-store.mjs'),
            ]);
            const app = apps.initializeApp(config);
            authApi = auth;
            appAuth = auth.getAuth(app);
            backend = storage.createCloudStore(firestore, firestore.getFirestore(app));
            chooseSave = storage.chooseSave;
            SaveConflict = storage.SaveConflict;
            auth.onAuthStateChanged(appAuth, user => void openAccount(user));
            button.onclick = async () => {
                if (starting || saving) return;
                if (appAuth.currentUser) {
                    if (connected) await flush();
                    else await openAccount(appAuth.currentUser);
                    return;
                }
                starting = true;
                try {
                    await authApi.signInWithPopup(appAuth, new authApi.GoogleAuthProvider());
                } catch (error) {
                    if (error.code !== 'auth/popup-closed-by-user') setStatus('Google girişi alınmadı.', 'Yenidən daxil ol');
                } finally {
                    starting = false;
                }
            };
            exit.onclick = async () => {
                if (saving) return;
                try { await authApi.signOut(appAuth); }
                catch { setStatus('Çıxış alınmadı. Yenidən yoxla.'); }
            };
            window.addEventListener('online', () => void flush());
        } catch {
            setStatus('Google girişi yüklənmədi.');
        }
    }

    window.DumanAccount = {
        attach(read, open) {
            readLocal = read;
            openProfile = open;
            void initialize().catch(() => {});
        },
        reply(result) {
            answered = true;
            replyValue = result;
        },
        onSave(uid, snapshot) {
            if (uid !== currentUid) return;
            pending = snapshot;
            if (!navigator.onLine) setStatus('Bu cihazda saxlanıb. İnternet gözlənilir.');
            void flush();
        },
    };
})();
