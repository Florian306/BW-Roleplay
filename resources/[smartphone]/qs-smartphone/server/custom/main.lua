local securedFileTypes = {
    'image',
    'audio',
    'video'
}

---@param source number
---@param fileType string
---@return { ok: boolean, presignedUrl?: string, error?: string }
lib.callback.register('phone:getPresignedUrl', function(source, fileType)
    if not table.includes(securedFileTypes, fileType) then
        Error('Invalid file type', fileType, 'source', source)
        return {
            ok = false,
            error = 'Invalid file type'
        }
    end

    local token = fivemanage and fivemanage.token or ''
    if token == '' then
        Error('FiveManage token is empty, please set a fivemanage token in the server/webhooks.lua file. If you are using custom server you can remove this error. its open source')
        return {
            ok = false,
            error = 'FiveManage token is empty. Set fivemanage.token in server/webhooks.lua'
        }
    end

    local url = ('https://api.fivemanage.com/api/v3/file/presigned-url?fileType=%s'):format(fileType)
    local promise = promise.new()

    PerformHttpRequest(url, function(err, text, headers)
        local data = json.decode(text)
        if not data then
            return promise:resolve({
                ok = false,
                error = 'Failed to decode presigned response'
            })
        end
        if data.status ~= 'ok' then
            Error('Failed to get presigned url', data)
            return promise:resolve({
                ok = false,
                error = data.message or 'Failed to get presigned URL from FiveManage'
            })
        end

        local presignedUrl = data.data and data.data.presignedUrl or ''
        if presignedUrl == '' then
            return promise:resolve({
                ok = false,
                error = 'Presigned URL is empty in FiveManage response'
            })
        end

        promise:resolve({
            ok = true,
            presignedUrl = presignedUrl
        })
    end, 'GET', nil, {
        Authorization = token
    })

    return Citizen.Await(promise)
end)
