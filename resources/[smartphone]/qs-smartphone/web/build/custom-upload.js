(function () {
    function resolveResourceName() {
        if (typeof window.GetParentResourceName === 'function') {
            return window.GetParentResourceName();
        }
        return 'qs-smartphone';
    }

    async function postNui(eventName, payload) {
        const resourceName = resolveResourceName();
        const response = await fetch(`https://${resourceName}/${eventName}`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json; charset=UTF-8',
            },
            body: JSON.stringify(payload || {}),
        });

        if (!response.ok) {
            throw new Error(`NUI request failed: ${eventName} (${response.status})`);
        }

        return response.json();
    }

    function readPresignedUrl(payload) {
        if (!payload) return '';
        if (payload.ok === false && typeof payload.error === 'string') {
            throw new Error(payload.error);
        }
        if (typeof payload.presignedUrl === 'string') return payload.presignedUrl;
        return '';
    }

    async function getPresignedUploadUrl(fileType) {
        const callbackData = await postNui('camera:upload:presigned', { fileType });
        const presignedUrl = readPresignedUrl(callbackData);
        if (!presignedUrl) {
            console.error('Presigned URL is missing in backend response. Did you set a fivemanage token in the server/webhooks.lua file?', callbackData);
            throw new Error('Presigned URL is missing in backend response. Did you set a fivemanage token in the server/webhooks.lua file?');
        }
        return presignedUrl;
    }

    async function uploadFormData(uploadUrl, blob, fileName) {
        const formData = new FormData();
        formData.append('file', blob, fileName);

        const response = await fetch(uploadUrl, {
            method: 'POST',
            body: formData,
        });

        if (!response.ok) {
            throw new Error(`Upload failed: ${response.status} ${response.statusText}`);
        }

        const responseText = await response.text();
        let parsed = null;
        if (responseText) {
            try {
                parsed = JSON.parse(responseText);
            } catch (_) {
                parsed = responseText;
            }
        }
        return parsed;
    }

    async function uploadByType(blob, fileName, fileType, extension) {
        if (!(blob instanceof Blob)) {
            throw new Error(`customUpload${fileType[0].toUpperCase() + fileType.slice(1)} expected a Blob`);
        }

        const resolvedFileName = `${(fileName || `${fileType}-${Date.now()}`).replace(/\.[a-z0-9]+$/i, '')}.${extension}`;
        const uploadUrl = await getPresignedUploadUrl(fileType);
        const uploadResponse = await uploadFormData(uploadUrl, blob, resolvedFileName);
        const id = uploadResponse && uploadResponse.data && uploadResponse.data.id ? uploadResponse.data.id : null;
        const url = uploadResponse && uploadResponse.data && uploadResponse.data.url ? uploadResponse.data.url : uploadUrl;

        return {
            id,
            url,
            uploadUrl,
            response: uploadResponse,
        };
    }

    window.customUploadImage = async function (blob, fileName) {
        return uploadByType(blob, fileName, 'image', 'webp');
    };

    window.customUploadVideo = async function (blob, fileName) {
        return uploadByType(blob, fileName, 'video', 'webm');
    };

    window.customUploadAudio = async function (blob, fileName) {
        const extMatch = /\.([a-z0-9]+)$/i.exec(fileName || '');
        const extension = extMatch ? extMatch[1].toLowerCase() : 'webm';
        return uploadByType(blob, fileName, 'audio', extension);
    };
})();
