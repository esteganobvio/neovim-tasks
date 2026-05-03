local Job = require('plenary.job')
local Path = require('plenary.path')
local utils = require('tasks.utils')

local function get_mise_tasks()
  local mise_tasks = {}

  local ok, job = pcall(Job.new, Job, {
    command = 'mise',
    args = { 'tasks', 'ls', '--no-header' },
    enable_recording = true,
  })
  if not ok then
    utils.notify("Unable to execute 'mise' command", vim.log.levels.WARN)
    return {}
  end
  job:sync()

  if job.code ~= 0 or job.signal ~= 0 then
    utils.notify('Unable to get list of available mise tasks', vim.log.levels.WARN)
    return {}
  end

  for _, line in ipairs(job:result()) do
    local task_name = line:match('^(%S+)')
    if task_name then
      mise_tasks[task_name] = function(module_config, _)
        return {
          cmd = module_config.cmd or 'mise',
          args = { 'run', task_name },
        }
      end
    end
  end

  return mise_tasks
end

return {
  params = { 'cmd' },
  condition = function() return Path:new('.mise.toml'):exists() or Path:new('mise.toml'):exists() or Path:new('.mise'):is_dir() end,
  tasks = setmetatable(get_mise_tasks(), {
    __index = function(_, task)
      return function(module_config, _)
        return {
          cmd = module_config.cmd or 'mise',
          args = { 'run', task },
        }
      end
    end,
  }),
}
