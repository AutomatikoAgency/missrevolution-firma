// Mantiene il comportamento del pulsante quando il dito viene rilasciato fuori dal bersaglio.
export default function acceptTouch (event) {
  if (!event.cancelable || event.touches.length || event.changedTouches.length !== 1) return false

  const { clientX, clientY } = event.changedTouches[0]
  const button = event.currentTarget
  const target = button.ownerDocument.elementFromPoint(clientX, clientY)
  if (!button.contains(target)) return false

  event.preventDefault()
  return true
}
